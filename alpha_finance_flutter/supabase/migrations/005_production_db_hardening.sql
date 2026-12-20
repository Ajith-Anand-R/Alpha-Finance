-- =============================================================================
-- Alpha Finance — Production Database Hardening Migration (005)
-- 1. Moves internal RLS SECURITY DEFINER helpers into non-exposed `private` schema
-- 2. Eliminates ALL 9 permissive `FOR ALL` write policies (closes OR-bypass!)
-- 3. Adds least-privilege grants (audit_logs strictly SELECT/INSERT only)
-- 4. Adds all missing FK & composite query indexes
-- 5. Adds auto-updated_at triggers for reliable LWW multi-device sync
-- 6. Adds atomic balanced-entry RPC & server-side privacy-redacted views
-- 7. Adds atomic one-time SHA-256 invitation redemption RPC
-- 8. Enables Supabase Realtime publication for live household sync
-- =============================================================================

-- 1. Non-exposed internal schema for RLS helpers & triggers
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create or replace function private.has_workspace_role(ws_id text, allowed_roles text[])
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.workspace_members wm
    where wm.workspace_id = ws_id
      and wm.user_id = (select auth.uid())
      and wm.is_active = true
      and wm.role = any(allowed_roles)
  );
$$;

create or replace function private.is_workspace_creator(ws_id text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.workspaces w
    where w.id = ws_id
      and w.created_by = (select auth.uid())
  );
$$;

create or replace function private.can_view_private_record(
  ws_id text,
  owner_uid uuid,
  vis text,
  shared_ids text[]
)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select
    (owner_uid = (select auth.uid()))
    or (
      (private.has_workspace_role(ws_id, array['OWNER','ADMIN','EDITOR','VIEWER']) or private.is_workspace_creator(ws_id))
      and (
        owner_uid is null
        or vis in ('FULLY_SHARED', 'AMOUNT_ONLY', 'SUMMARY_ONLY')
        or (vis = 'SELECTIVE' and (select auth.uid())::text = any(shared_ids))
      )
    );
$$;

create or replace function private.enforce_journal_line_tenant_integrity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  entry_ws text;
  acc_ws text;
begin
  select workspace_id into entry_ws from public.journal_entries where id = new.entry_id;
  select workspace_id into acc_ws from public.accounts where id = new.account_id;

  if entry_ws is null or acc_ws is null then
    raise exception 'Referenced journal entry or account does not exist';
  end if;
  if new.workspace_id <> entry_ws or new.workspace_id <> acc_ws then
    raise exception 'Cross-workspace journal line violation blocked';
  end if;
  return new;
end;
$$;

create or replace function private.prevent_owner_escalation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.role = 'OWNER' and not (
    private.has_workspace_role(new.workspace_id, array['OWNER'])
    or private.is_workspace_creator(new.workspace_id)
  ) then
    raise exception 'Only workspace OWNER can assign OWNER role';
  end if;
  return new;
end;
$$;

create or replace function private.set_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

revoke all on all functions in schema private from public, anon;
grant execute on function private.has_workspace_role(text, text[]) to authenticated;
grant execute on function private.is_workspace_creator(text) to authenticated;
grant execute on function private.can_view_private_record(text, uuid, text, text[]) to authenticated;
grant execute on function private.set_updated_at() to authenticated;

-- 2. Rewire existing triggers to private.* helpers
drop trigger if exists trg_jl_tenant_integrity on public.journal_lines;
create trigger trg_jl_tenant_integrity
  before insert or update on public.journal_lines
  for each row execute function private.enforce_journal_line_tenant_integrity();

drop trigger if exists trg_prevent_owner_escalation on public.workspace_members;
create trigger trg_prevent_owner_escalation
  before insert or update on public.workspace_members
  for each row execute function private.prevent_owner_escalation();

-- Auto updated_at triggers for reliable LWW multi-device sync
do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'workspaces', 'workspace_members', 'accounts', 'journal_entries',
    'budgets', 'savings_goals', 'bills_debts', 'investments', 'recurring_rules'
  ] loop
    execute format('drop trigger if exists trg_set_updated_at on public.%I', tbl);
    execute format(
      'create trigger trg_set_updated_at before update on public.%I for each row execute function private.set_updated_at()',
      tbl
    );
  end loop;
end $$;

-- 3. Replace ALL policies: explicit SELECT / INSERT / UPDATE / DELETE (zero FOR ALL!)

-- workspaces
drop policy if exists "ws_select" on public.workspaces;
drop policy if exists "ws_insert" on public.workspaces;
drop policy if exists "ws_update" on public.workspaces;
drop policy if exists "ws_delete" on public.workspaces;
create policy "ws_select" on public.workspaces for select to authenticated
  using (created_by = (select auth.uid()) or private.has_workspace_role(id, array['OWNER','ADMIN','EDITOR','VIEWER']));
create policy "ws_insert" on public.workspaces for insert to authenticated
  with check (created_by = (select auth.uid()));
create policy "ws_update" on public.workspaces for update to authenticated
  using (private.has_workspace_role(id, array['OWNER','ADMIN']) or created_by = (select auth.uid()))
  with check (private.has_workspace_role(id, array['OWNER','ADMIN']) or created_by = (select auth.uid()));
create policy "ws_delete" on public.workspaces for delete to authenticated
  using (private.has_workspace_role(id, array['OWNER']) or created_by = (select auth.uid()));

-- workspace_members
drop policy if exists "members_select" on public.workspace_members;
drop policy if exists "members_insert" on public.workspace_members;
drop policy if exists "members_update" on public.workspace_members;
drop policy if exists "members_delete" on public.workspace_members;
create policy "members_select" on public.workspace_members for select to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']) or user_id = (select auth.uid()) or private.is_workspace_creator(workspace_id));
create policy "members_insert" on public.workspace_members for insert to authenticated
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or private.is_workspace_creator(workspace_id));
create policy "members_update" on public.workspace_members for update to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN']))
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN']));
create policy "members_delete" on public.workspace_members for delete to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN']));

-- accounts (strict owner/privacy enforcement — zero OR-bypass!)
drop policy if exists "accounts_select" on public.accounts;
drop policy if exists "accounts_write" on public.accounts;
drop policy if exists "accounts_insert" on public.accounts;
drop policy if exists "accounts_update" on public.accounts;
drop policy if exists "accounts_delete" on public.accounts;
create policy "accounts_select" on public.accounts for select to authenticated
  using (private.can_view_private_record(workspace_id, owner_user_id, visibility, shared_with_user_ids));
create policy "accounts_insert" on public.accounts for insert to authenticated
  with check (
    (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id))
    and (owner_user_id is null or owner_user_id = (select auth.uid()))
  );
create policy "accounts_update" on public.accounts for update to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  )
  with check (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  );
create policy "accounts_delete" on public.accounts for delete to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and private.has_workspace_role(workspace_id, array['OWNER','ADMIN']))
  );

-- journal_entries (strict owner/privacy enforcement — zero OR-bypass!)
drop policy if exists "je_select" on public.journal_entries;
drop policy if exists "je_write" on public.journal_entries;
drop policy if exists "je_insert" on public.journal_entries;
drop policy if exists "je_update" on public.journal_entries;
drop policy if exists "je_delete" on public.journal_entries;
create policy "je_select" on public.journal_entries for select to authenticated
  using (private.can_view_private_record(workspace_id, owner_user_id, visibility, shared_with_user_ids));
create policy "je_insert" on public.journal_entries for insert to authenticated
  with check (
    (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id))
    and (owner_user_id is null or owner_user_id = (select auth.uid()))
  );
create policy "je_update" on public.journal_entries for update to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  )
  with check (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  );
create policy "je_delete" on public.journal_entries for delete to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and private.has_workspace_role(workspace_id, array['OWNER','ADMIN']))
  );

-- journal_lines (strictly inherits parent journal_entry privacy!)
drop policy if exists "jl_select" on public.journal_lines;
drop policy if exists "jl_write" on public.journal_lines;
drop policy if exists "jl_insert" on public.journal_lines;
drop policy if exists "jl_update" on public.journal_lines;
drop policy if exists "jl_delete" on public.journal_lines;
create policy "jl_select" on public.journal_lines for select to authenticated
  using (
    exists (
      select 1 from public.journal_entries je
      where je.id = entry_id
        and private.can_view_private_record(je.workspace_id, je.owner_user_id, je.visibility, je.shared_with_user_ids)
    )
  );
create policy "jl_insert" on public.journal_lines for insert to authenticated
  with check (
    exists (
      select 1 from public.journal_entries je
      where je.id = entry_id
        and je.workspace_id = journal_lines.workspace_id
        and (
          je.owner_user_id = (select auth.uid())
          or (je.owner_user_id is null and (private.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(je.workspace_id)))
          or (je.visibility = 'FULLY_SHARED' and private.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']))
        )
    )
  );
create policy "jl_update" on public.journal_lines for update to authenticated
  using (
    exists (
      select 1 from public.journal_entries je
      where je.id = entry_id
        and (
          je.owner_user_id = (select auth.uid())
          or (je.owner_user_id is null and (private.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(je.workspace_id)))
          or (je.visibility = 'FULLY_SHARED' and private.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']))
        )
    )
  )
  with check (
    exists (
      select 1 from public.journal_entries je
      where je.id = entry_id
        and je.workspace_id = journal_lines.workspace_id
        and (
          je.owner_user_id = (select auth.uid())
          or (je.owner_user_id is null and (private.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(je.workspace_id)))
          or (je.visibility = 'FULLY_SHARED' and private.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']))
        )
    )
  );
create policy "jl_delete" on public.journal_lines for delete to authenticated
  using (
    exists (
      select 1 from public.journal_entries je
      where je.id = entry_id
        and (
          je.owner_user_id = (select auth.uid())
          or (je.owner_user_id is null and (private.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(je.workspace_id)))
          or (je.visibility = 'FULLY_SHARED' and private.has_workspace_role(je.workspace_id, array['OWNER','ADMIN']))
        )
    )
  );

-- investments (strict owner/privacy enforcement!)
drop policy if exists "inv_select" on public.investments;
drop policy if exists "inv_write" on public.investments;
drop policy if exists "inv_insert" on public.investments;
drop policy if exists "inv_update" on public.investments;
drop policy if exists "inv_delete" on public.investments;
create policy "inv_select" on public.investments for select to authenticated
  using (private.can_view_private_record(workspace_id, owner_user_id, visibility, shared_with_user_ids));
create policy "inv_insert" on public.investments for insert to authenticated
  with check (
    (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id))
    and (owner_user_id is null or owner_user_id = (select auth.uid()))
  );
create policy "inv_update" on public.investments for update to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  )
  with check (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  );
create policy "inv_delete" on public.investments for delete to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and private.has_workspace_role(workspace_id, array['OWNER','ADMIN']))
  );

-- audit_logs (append-only)
drop policy if exists "audit_select" on public.audit_logs;
drop policy if exists "audit_insert" on public.audit_logs;
create policy "audit_select" on public.audit_logs for select to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']) or private.is_workspace_creator(workspace_id));
create policy "audit_insert" on public.audit_logs for insert to authenticated
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));

-- budgets (explicit split policies)
drop policy if exists "budgets_select" on public.budgets;
drop policy if exists "budgets_write" on public.budgets;
create policy "budgets_select" on public.budgets for select to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']) or private.is_workspace_creator(workspace_id));
create policy "budgets_insert" on public.budgets for insert to authenticated
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));
create policy "budgets_update" on public.budgets for update to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id))
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));
create policy "budgets_delete" on public.budgets for delete to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));

-- savings_goals (explicit split policies)
drop policy if exists "goals_select" on public.savings_goals;
drop policy if exists "goals_write" on public.savings_goals;
create policy "goals_select" on public.savings_goals for select to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']) or private.is_workspace_creator(workspace_id));
create policy "goals_insert" on public.savings_goals for insert to authenticated
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));
create policy "goals_update" on public.savings_goals for update to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id))
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));
create policy "goals_delete" on public.savings_goals for delete to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));

-- bills_debts (explicit split policies)
drop policy if exists "bills_select" on public.bills_debts;
drop policy if exists "bills_write" on public.bills_debts;
create policy "bills_select" on public.bills_debts for select to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']) or private.is_workspace_creator(workspace_id));
create policy "bills_insert" on public.bills_debts for insert to authenticated
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));
create policy "bills_update" on public.bills_debts for update to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id))
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));
create policy "bills_delete" on public.bills_debts for delete to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));

-- recurring_rules (explicit split policies)
drop policy if exists "rec_select" on public.recurring_rules;
drop policy if exists "rec_write" on public.recurring_rules;
create policy "rec_select" on public.recurring_rules for select to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR','VIEWER']) or private.is_workspace_creator(workspace_id));
create policy "rec_insert" on public.recurring_rules for insert to authenticated
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));
create policy "rec_update" on public.recurring_rules for update to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id))
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));
create policy "rec_delete" on public.recurring_rules for delete to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or private.is_workspace_creator(workspace_id));

-- workspace_invitations (explicit split policies)
drop policy if exists "invites_select" on public.workspace_invitations;
drop policy if exists "invites_write" on public.workspace_invitations;
create policy "invites_select" on public.workspace_invitations for select to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or created_by = (select auth.uid()));
create policy "invites_insert" on public.workspace_invitations for insert to authenticated
  with check (
    (private.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or private.is_workspace_creator(workspace_id))
    and created_by = (select auth.uid())
  );
create policy "invites_update" on public.workspace_invitations for update to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or created_by = (select auth.uid()))
  with check (private.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or created_by = (select auth.uid()));
create policy "invites_delete" on public.workspace_invitations for delete to authenticated
  using (private.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or created_by = (select auth.uid()));

-- Drop exposed SECURITY DEFINER helpers from public schema (no RPC surface!)
drop function if exists public.can_view_private_record(text, uuid, text, text[]);
drop function if exists public.has_workspace_role(text, text[]);
drop function if exists public.is_workspace_creator(text);
drop function if exists public.prevent_owner_escalation();
drop function if exists public.enforce_journal_line_tenant_integrity();

-- Revoke execute on event trigger function from public roles
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
revoke execute on function public.assert_journal_entry_balanced(text) from public, anon;
grant execute on function public.assert_journal_entry_balanced(text) to authenticated;

-- 4. Least-privilege table grants
revoke all on all tables in schema public from public, anon;
revoke truncate, trigger, references on all tables in schema public from authenticated;
revoke update, delete on public.audit_logs from authenticated;

-- 5. Missing FK & high-value composite indexes
create index if not exists idx_accounts_owner_uid on public.accounts(owner_user_id);
create index if not exists idx_investments_owner_uid on public.investments(owner_user_id);
create index if not exists idx_je_owner_uid on public.journal_entries(owner_user_id);
create index if not exists idx_ws_invites_created_by on public.workspace_invitations(created_by);
create index if not exists idx_je_ws_del_ts on public.journal_entries(workspace_id, is_deleted, timestamp_millis desc);
create index if not exists idx_je_fp on public.journal_entries(workspace_id, content_fingerprint) where content_fingerprint <> '';
create index if not exists idx_bills_due on public.bills_debts(workspace_id, is_paid, due_date_millis);
create index if not exists idx_audit_entry on public.audit_logs(entry_id);
create index if not exists idx_audit_ts on public.audit_logs(workspace_id, timestamp_millis);

-- 6. Server-side column-redacted privacy views (security_invoker = true!)
create or replace view public.journal_entries_safe
with (security_invoker = true)
as
select
  je.id,
  je.workspace_id,
  je.timestamp_millis,
  je.kind,
  case
    when je.owner_user_id is null or je.owner_user_id = (select auth.uid()) or je.visibility in ('FULLY_SHARED','SELECTIVE')
      then je.title
    else 'Private Item'
  end as title,
  case
    when je.owner_user_id is null or je.owner_user_id = (select auth.uid()) or je.visibility in ('FULLY_SHARED','SELECTIVE')
      then je.merchant
    else 'Private Item'
  end as merchant,
  je.payment_method,
  case
    when je.owner_user_id is null or je.owner_user_id = (select auth.uid()) or je.visibility in ('FULLY_SHARED','SELECTIVE')
      then je.reference_id
    else ''
  end as reference_id,
  case
    when je.owner_user_id is null or je.owner_user_id = (select auth.uid()) or je.visibility in ('FULLY_SHARED','SELECTIVE')
      then je.notes
    else ''
  end as notes,
  case
    when je.owner_user_id is null or je.owner_user_id = (select auth.uid()) or je.visibility in ('FULLY_SHARED','SELECTIVE')
      then je.tags_csv
    else ''
  end as tags_csv,
  je.member_id,
  je.import_source,
  je.reconciliation_status,
  je.confidence_score,
  je.linked_entry_id,
  je.is_recurring,
  je.is_deleted,
  je.updated_at,
  je.version,
  je.owner_user_id,
  je.visibility,
  je.shared_with_user_ids
from public.journal_entries je
where (
  je.owner_user_id is null
  or je.owner_user_id = (select auth.uid())
  or je.visibility <> 'SUMMARY_ONLY'
);

create or replace view public.accounts_safe
with (security_invoker = true)
as
select
  a.id,
  a.workspace_id,
  case
    when a.owner_user_id is null or a.owner_user_id = (select auth.uid()) or a.visibility in ('FULLY_SHARED','SELECTIVE')
      then a.name
    else 'Private Account'
  end as name,
  a.type,
  case
    when a.owner_user_id is null or a.owner_user_id = (select auth.uid()) or a.visibility in ('FULLY_SHARED','SELECTIVE')
      then a.institution
    else ''
  end as institution,
  case
    when a.owner_user_id is null or a.owner_user_id = (select auth.uid()) or a.visibility in ('FULLY_SHARED','SELECTIVE')
      then a.last_four_digits
    else ''
  end as last_four_digits,
  a.credit_limit_paise,
  a.is_default_cash,
  a.is_active,
  a.updated_at,
  a.owner_user_id,
  a.visibility,
  a.shared_with_user_ids
from public.accounts a
where (
  a.owner_user_id is null
  or a.owner_user_id = (select auth.uid())
  or a.visibility <> 'SUMMARY_ONLY'
);

create or replace view public.investments_safe
with (security_invoker = true)
as
select
  i.id,
  i.workspace_id,
  case
    when i.owner_user_id is null or i.owner_user_id = (select auth.uid()) or i.visibility in ('FULLY_SHARED','SELECTIVE')
      then i.name
    else 'Private Holding'
  end as name,
  i.type,
  case
    when i.owner_user_id is null or i.owner_user_id = (select auth.uid()) or i.visibility in ('FULLY_SHARED','SELECTIVE')
      then i.symbol_or_folio
    else ''
  end as symbol_or_folio,
  i.quantity,
  i.avg_buy_price_paise,
  i.current_price_paise,
  i.interest_rate_bps,
  i.updated_at,
  i.owner_user_id,
  i.visibility,
  i.shared_with_user_ids
from public.investments i
where (
  i.owner_user_id is null
  or i.owner_user_id = (select auth.uid())
  or i.visibility <> 'SUMMARY_ONLY'
);

create or replace view public.workspace_monthly_summary
with (security_invoker = true)
as
select
  je.workspace_id,
  to_char(to_timestamp(je.timestamp_millis / 1000.0) at time zone 'UTC', 'YYYY-MM') as month_utc,
  coalesce(sum(case when je.kind = 'income' then jl.credit_paise else 0 end), 0)::bigint as income_paise,
  coalesce(sum(case when je.kind = 'expense' then jl.debit_paise when je.kind = 'refund' then -jl.credit_paise else 0 end), 0)::bigint as expense_paise,
  count(distinct je.id)::bigint as entry_count
from public.journal_entries je
join public.journal_lines jl on jl.entry_id = je.id
where je.is_deleted = false
group by je.workspace_id, to_char(to_timestamp(je.timestamp_millis / 1000.0) at time zone 'UTC', 'YYYY-MM');

revoke all on public.journal_entries_safe, public.accounts_safe, public.investments_safe, public.workspace_monthly_summary from public, anon;
grant select on public.journal_entries_safe, public.accounts_safe, public.investments_safe, public.workspace_monthly_summary to authenticated;

-- 7. Atomic balanced journal entry RPC (SECURITY INVOKER — inherits full RLS!)
create or replace function public.upsert_balanced_journal_entry(
  p_entry jsonb,
  p_lines jsonb
)
returns text
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_entry_id text := p_entry->>'id';
  v_ws_id text := p_entry->>'workspace_id';
  v_line jsonb;
  v_dr bigint := 0;
  v_cr bigint := 0;
  v_cnt int := 0;
begin
  if (select auth.uid()) is null then
    raise exception 'Authentication required';
  end if;
  if v_entry_id is null or v_ws_id is null then
    raise exception 'entry id and workspace_id are required';
  end if;
  if jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) < 2 then
    raise exception 'Journal entry requires at least 2 lines';
  end if;

  for v_line in select * from jsonb_array_elements(p_lines) loop
    v_dr := v_dr + coalesce((v_line->>'debit_paise')::bigint, 0);
    v_cr := v_cr + coalesce((v_line->>'credit_paise')::bigint, 0);
    v_cnt := v_cnt + 1;
  end loop;

  if v_cnt < 2 or v_dr <= 0 or v_dr <> v_cr then
    raise exception 'Unbalanced journal entry %: lines=%, dr=%, cr=%', v_entry_id, v_cnt, v_dr, v_cr;
  end if;

  insert into public.journal_entries (
    id, workspace_id, timestamp_millis, kind, title, merchant, payment_method,
    reference_id, notes, tags_csv, member_id, import_source, reconciliation_status,
    confidence_score, linked_entry_id, content_fingerprint, is_deleted,
    owner_user_id, visibility, shared_with_user_ids, updated_at
  ) values (
    v_entry_id,
    v_ws_id,
    (p_entry->>'timestamp_millis')::bigint,
    p_entry->>'kind',
    p_entry->>'title',
    coalesce(p_entry->>'merchant', ''),
    coalesce(p_entry->>'payment_method', 'upi'),
    coalesce(p_entry->>'reference_id', ''),
    coalesce(p_entry->>'notes', ''),
    coalesce(p_entry->>'tags_csv', ''),
    p_entry->>'member_id',
    coalesce(p_entry->>'import_source', 'manual'),
    coalesce(p_entry->>'reconciliation_status', 'PENDING'),
    coalesce((p_entry->>'confidence_score')::real, 1.0),
    p_entry->>'linked_entry_id',
    coalesce(p_entry->>'content_fingerprint', ''),
    coalesce((p_entry->>'is_deleted')::boolean, false),
    coalesce(nullif(p_entry->>'owner_user_id', '')::uuid, (select auth.uid())),
    coalesce(p_entry->>'visibility', 'FULLY_SHARED'),
    coalesce(
      array(select jsonb_array_elements_text(coalesce(p_entry->'shared_with_user_ids', '[]'::jsonb))),
      '{}'::text[]
    ),
    coalesce((p_entry->>'updated_at')::timestamptz, now())
  )
  on conflict (id) do update set
    timestamp_millis = excluded.timestamp_millis,
    kind = excluded.kind,
    title = excluded.title,
    merchant = excluded.merchant,
    payment_method = excluded.payment_method,
    reference_id = excluded.reference_id,
    notes = excluded.notes,
    tags_csv = excluded.tags_csv,
    member_id = excluded.member_id,
    import_source = excluded.import_source,
    reconciliation_status = excluded.reconciliation_status,
    confidence_score = excluded.confidence_score,
    linked_entry_id = excluded.linked_entry_id,
    content_fingerprint = excluded.content_fingerprint,
    is_deleted = excluded.is_deleted,
    visibility = excluded.visibility,
    shared_with_user_ids = excluded.shared_with_user_ids,
    updated_at = now();

  delete from public.journal_lines where entry_id = v_entry_id;

  for v_line in select * from jsonb_array_elements(p_lines) loop
    insert into public.journal_lines (
      id, entry_id, workspace_id, account_id, debit_paise, credit_paise, category, memo, member_id
    ) values (
      v_line->>'id',
      v_entry_id,
      v_ws_id,
      v_line->>'account_id',
      coalesce((v_line->>'debit_paise')::bigint, 0),
      coalesce((v_line->>'credit_paise')::bigint, 0),
      coalesce(v_line->>'category', ''),
      coalesce(v_line->>'memo', ''),
      v_line->>'member_id'
    );
  end loop;

  perform public.assert_journal_entry_balanced(v_entry_id);
  return v_entry_id;
end;
$$;

revoke execute on function public.upsert_balanced_journal_entry(jsonb, jsonb) from public, anon;
grant execute on function public.upsert_balanced_journal_entry(jsonb, jsonb) to authenticated;

-- 8. Atomic one-time invite redemption RPC (checks auth.uid() & SHA-256 hash!)
create or replace function public.accept_workspace_invitation(
  p_invite_code text,
  p_display_name text default 'Family Member'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_clean text;
  v_hash text;
  v_inv record;
  v_member_id text;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  v_clean := upper(regexp_replace(coalesce(p_invite_code, ''), '^AF-|-|\s', '', 'gi'));
  if length(v_clean) < 12 then
    raise exception 'Invalid invitation code format';
  end if;

  v_hash := encode(extensions.digest('af_inv:' || v_clean, 'sha256'), 'hex');

  update public.workspace_invitations
  set status = 'ACCEPTED'
  where token_hash = v_hash
    and status = 'PENDING'
    and expires_at > now()
    and role in ('ADMIN', 'EDITOR', 'VIEWER')
  returning * into v_inv;

  if not found then
    raise exception 'Invitation invalid, expired, or already used';
  end if;

  v_member_id := 'mem_' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 12);
  insert into public.workspace_members (
    id, workspace_id, user_id, name, relationship, role, is_active
  ) values (
    v_member_id,
    v_inv.workspace_id,
    v_uid,
    coalesce(nullif(trim(p_display_name), ''), 'Family Member'),
    'Member',
    v_inv.role,
    true
  );

  return jsonb_build_object(
    'workspace_id', v_inv.workspace_id,
    'member_id', v_member_id,
    'role', v_inv.role
  );
end;
$$;

revoke execute on function public.accept_workspace_invitation(text, text) from public, anon;
grant execute on function public.accept_workspace_invitation(text, text) to authenticated;

-- 9. Enable Supabase Realtime publication for live household sync
do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'journal_entries', 'accounts', 'budgets', 'savings_goals',
    'bills_debts', 'investments', 'workspace_members'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = tbl
    ) then
      execute format('alter publication supabase_realtime add table public.%I', tbl);
    end if;
  end loop;
end $$;
