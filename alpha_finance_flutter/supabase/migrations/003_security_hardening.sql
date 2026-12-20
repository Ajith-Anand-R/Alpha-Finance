-- =============================================================================
-- Alpha Finance — Security Hardening Migration (003)
-- Remediates SEC-02 (cross-tenant journal_lines IDOR), SEC-04 (public RLS &
-- owner privilege escalation), and SEC-08 (append-only audit_logs).
-- =============================================================================

create or replace function public.enforce_journal_line_tenant_integrity()
returns trigger
language plpgsql
security definer
set search_path = public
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

drop trigger if exists trg_jl_tenant_integrity on public.journal_lines;
create trigger trg_jl_tenant_integrity
  before insert or update on public.journal_lines
  for each row execute function public.enforce_journal_line_tenant_integrity();

revoke execute on function public.enforce_journal_line_tenant_integrity() from anon, public;

create or replace function public.prevent_audit_log_mutation()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  raise exception 'audit_logs is strictly append-only; UPDATE and DELETE are prohibited';
end;
$$;

drop trigger if exists trg_audit_no_update on public.audit_logs;
create trigger trg_audit_no_update
  before update or delete on public.audit_logs
  for each row execute function public.prevent_audit_log_mutation();

revoke execute on function public.prevent_audit_log_mutation() from anon, public;

create or replace function public.prevent_owner_escalation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.role = 'OWNER' and not (
    public.has_workspace_role(new.workspace_id, array['OWNER'])
    or public.is_workspace_creator(new.workspace_id)
  ) then
    raise exception 'Only workspace OWNER can assign OWNER role';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_owner_escalation on public.workspace_members;
create trigger trg_prevent_owner_escalation
  before insert or update on public.workspace_members
  for each row execute function public.prevent_owner_escalation();

revoke execute on function public.prevent_owner_escalation() from anon, public;

alter policy "ws_select" on public.workspaces to authenticated;
alter policy "ws_insert" on public.workspaces to authenticated;
alter policy "ws_update" on public.workspaces to authenticated
  with check (public.has_workspace_role(id, array['OWNER','ADMIN']) or created_by = (select auth.uid()));
alter policy "ws_delete" on public.workspaces to authenticated;

alter policy "members_select" on public.workspace_members to authenticated;
alter policy "members_insert" on public.workspace_members to authenticated;
alter policy "members_update" on public.workspace_members to authenticated
  with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN']));
alter policy "members_delete" on public.workspace_members to authenticated;

alter policy "accounts_select" on public.accounts to authenticated;
alter policy "accounts_write" on public.accounts to authenticated;
alter policy "je_select" on public.journal_entries to authenticated;
alter policy "je_write" on public.journal_entries to authenticated;
alter policy "jl_select" on public.journal_lines to authenticated;
alter policy "jl_write" on public.journal_lines to authenticated;
alter policy "audit_select" on public.audit_logs to authenticated;
alter policy "audit_insert" on public.audit_logs to authenticated;
alter policy "budgets_select" on public.budgets to authenticated;
alter policy "budgets_write" on public.budgets to authenticated;
alter policy "goals_select" on public.savings_goals to authenticated;
alter policy "goals_write" on public.savings_goals to authenticated;
alter policy "bills_select" on public.bills_debts to authenticated;
alter policy "bills_write" on public.bills_debts to authenticated;
alter policy "inv_select" on public.investments to authenticated;
alter policy "inv_write" on public.investments to authenticated;
alter policy "rec_select" on public.recurring_rules to authenticated;
alter policy "rec_write" on public.recurring_rules to authenticated;

revoke all on all tables in schema public from anon;
