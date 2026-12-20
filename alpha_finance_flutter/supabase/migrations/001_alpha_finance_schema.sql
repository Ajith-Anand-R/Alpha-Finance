-- =============================================================================
-- Alpha Finance — Production Household Financial Management Schema (Supabase)
-- Double-Entry Accounting + Multi-Member RBAC + Offline-First Sync + Audit Chain
-- =============================================================================

create extension if not exists "pgcrypto";

-- 1. Households / Workspaces (Personal or Family)
create table if not exists public.workspaces (
  id text primary key,
  name text not null,
  type text not null check (type in ('PERSONAL', 'FAMILY')),
  currency text not null default 'INR',
  fy_start_month int not null default 4 check (fy_start_month between 1 and 12),
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  version int not null default 1,
  deleted_at timestamptz
);

-- 2. Household Members & RBAC Permissions
create table if not exists public.workspace_members (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  user_id uuid references auth.users(id) on delete set null,
  name text not null,
  relationship text not null default 'Member',
  role text not null check (role in ('OWNER', 'ADMIN', 'EDITOR', 'VIEWER')),
  color_hex text not null default '#0E7C66',
  monthly_allowance_paise bigint not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_ws_members_ws on public.workspace_members(workspace_id);
create index if not exists idx_ws_members_user on public.workspace_members(user_id);

-- Security-definer helper to check membership role without recursive RLS
create or replace function public.has_workspace_role(ws_id text, allowed_roles text[])
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.workspace_members wm
    where wm.workspace_id = ws_id
      and wm.user_id = auth.uid()
      and wm.is_active = true
      and wm.role = any(allowed_roles)
  );
$$;

-- 3. Double-Entry Chart of Accounts
create table if not exists public.accounts (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  name text not null,
  type text not null, -- BANK_SAVINGS, CASH_IN_HAND, UPI_WALLET, CREDIT_CARD, LOAN, INVESTMENT, EXPENSE_CATEGORY, etc.
  institution text not null default '',
  last_four_digits text not null default '', -- Never store full card numbers!
  credit_limit_paise bigint not null default 0,
  is_default_cash boolean not null default false,
  is_active boolean not null default true,
  updated_at timestamptz not null default now(),
  version int not null default 1,
  deleted_at timestamptz
);

create index if not exists idx_accounts_ws on public.accounts(workspace_id);

-- 4. Journal Entries (Double-Entry Header)
create table if not exists public.journal_entries (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  timestamp_millis bigint not null,
  kind text not null, -- EXPENSE, INCOME, TRANSFER, CASH_WITHDRAWAL, CASH_DEPOSIT, CREDIT_CARD_PAYMENT, REFUND, REVERSAL, OPENING_BALANCE, etc.
  title text not null,
  merchant text not null default '',
  payment_method text not null default 'UPI',
  reference_id text not null default '',
  notes text not null default '', -- Sensitive data auto-redacted client-side
  tags_csv text not null default '',
  member_id text,
  import_source text not null default 'MANUAL',
  reconciliation_status text not null default 'PENDING',
  confidence_score real not null default 1.0,
  linked_entry_id text,
  content_fingerprint text not null default '',
  is_recurring boolean not null default false,
  is_deleted boolean not null default false,
  updated_at timestamptz not null default now(),
  version int not null default 1
);

create index if not exists idx_je_ws_ts on public.journal_entries(workspace_id, timestamp_millis desc);
create index if not exists idx_je_ref on public.journal_entries(reference_id);

-- 5. Journal Lines (Balanced Debit/Credit Postings in exact integer paise)
create table if not exists public.journal_lines (
  id text primary key,
  entry_id text not null references public.journal_entries(id) on delete cascade,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  account_id text not null references public.accounts(id) on delete restrict,
  debit_paise bigint not null default 0 check (debit_paise >= 0),
  credit_paise bigint not null default 0 check (credit_paise >= 0),
  category text not null default '',
  memo text not null default '',
  member_id text,
  constraint chk_one_side check ((debit_paise > 0 and credit_paise = 0) or (credit_paise > 0 and debit_paise = 0))
);

create index if not exists idx_jl_entry on public.journal_lines(entry_id);
create index if not exists idx_jl_account on public.journal_lines(account_id);

-- 6. Tamper-Evident Audit Hash Chain
create table if not exists public.audit_logs (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  entry_id text not null,
  action text not null,
  actor_member_id text not null,
  summary text not null,
  timestamp_millis bigint not null,
  previous_hash text not null,
  record_hash text not null
);

-- 7. Budgets, Savings Goals, Bills/Debts, Investments, Recurring Rules
create table if not exists public.budgets (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  category text not null,
  period text not null check (period in ('DAILY', 'WEEKLY', 'MONTHLY', 'ANNUAL')),
  limit_paise bigint not null check (limit_paise > 0),
  alert_threshold_percent int not null default 80,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.savings_goals (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  name text not null,
  target_paise bigint not null check (target_paise > 0),
  saved_paise bigint not null default 0,
  target_date_millis bigint not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.bills_debts (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  name text not null,
  category text not null,
  amount_paise bigint not null check (amount_paise > 0),
  due_date_millis bigint not null,
  frequency text not null,
  counterparty text not null default '',
  is_paid boolean not null default false,
  auto_remind boolean not null default true,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.investments (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  name text not null,
  type text not null, -- GOLD, SILVER, STOCK, ETF, MUTUAL_FUND, FIXED_DEPOSIT, EPF, PPF, etc.
  symbol_or_folio text not null default '',
  quantity double precision not null,
  avg_buy_price_paise bigint not null,
  current_price_paise bigint not null,
  interest_rate_bps int not null default 0,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.recurring_rules (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  title text not null,
  kind text not null,
  amount_paise bigint not null check (amount_paise > 0),
  from_account_id text not null,
  to_account_id text not null,
  category text not null,
  payment_method text not null,
  frequency text not null,
  next_run_millis bigint not null,
  is_active boolean not null default true,
  updated_at timestamptz not null default now()
);

-- =============================================================================
-- Enable Row-Level Security (RLS) on EVERY table
-- =============================================================================
alter table public.workspaces enable row level security;
alter table public.workspace_members enable row level security;
alter table public.accounts enable row level security;
alter table public.journal_entries enable row level security;
alter table public.journal_lines enable row level security;
alter table public.audit_logs enable row level security;
alter table public.budgets enable row level security;
alter table public.savings_goals enable row level security;
alter table public.bills_debts enable row level security;
alter table public.investments enable row level security;
alter table public.recurring_rules enable row level security;

-- Workspaces policies
create policy "ws_select" on public.workspaces for select
  using (created_by = auth.uid() or public.has_workspace_role(id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "ws_insert" on public.workspaces for insert
  with check (created_by = auth.uid());
create policy "ws_update" on public.workspaces for update
  using (public.has_workspace_role(id, array['OWNER','ADMIN']));

-- Members policies
create policy "members_select" on public.workspace_members for select
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']) or user_id = auth.uid());
create policy "members_write" on public.workspace_members for all
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN']))
  with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN']));

-- Accounts policies
create policy "accounts_select" on public.accounts for select
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "accounts_write" on public.accounts for all
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']));

-- Journal Entries & Lines policies (VIEWER read-only, EDITOR+ write)
create policy "je_select" on public.journal_entries for select
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "je_write" on public.journal_entries for all
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']));

create policy "jl_select" on public.journal_lines for select
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "jl_write" on public.journal_lines for all
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']));

-- Audit Logs (append-only for EDITOR+, readable by all members)
create policy "audit_select" on public.audit_logs for select
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "audit_insert" on public.audit_logs for insert
  with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']));

-- Household planning tables
create policy "budgets_select" on public.budgets for select using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "budgets_write" on public.budgets for all using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR'])) with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']));

create policy "goals_select" on public.savings_goals for select using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "goals_write" on public.savings_goals for all using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR'])) with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']));

create policy "bills_select" on public.bills_debts for select using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "bills_write" on public.bills_debts for all using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR'])) with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']));

create policy "inv_select" on public.investments for select using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "inv_write" on public.investments for all using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR'])) with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']));

create policy "rec_select" on public.recurring_rules for select using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "rec_write" on public.recurring_rules for all using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR'])) with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']));

-- =============================================================================
-- Server-side Double-Entry Balance Verification Trigger (deferrable safety net)
-- =============================================================================
create or replace function public.assert_journal_entry_balanced(target_entry_id text)
returns void
language plpgsql
as $$
declare
  dr_sum bigint;
  cr_sum bigint;
  line_cnt int;
begin
  select coalesce(sum(debit_paise), 0), coalesce(sum(credit_paise), 0), count(*)
    into dr_sum, cr_sum, line_cnt
  from public.journal_lines
  where entry_id = target_entry_id;

  if line_cnt < 2 or dr_sum <= 0 or dr_sum <> cr_sum then
    raise exception 'Unbalanced journal entry %: lines=%, dr=%, cr=%', target_entry_id, line_cnt, dr_sum, cr_sum;
  end if;
end;
$$;
