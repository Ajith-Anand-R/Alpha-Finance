-- =============================================================================
-- Alpha Finance — Sync, Audit Integrity & Ownership Safety Migration (006)
-- 1. Adds server-side SHA-256 audit hash-chain verifier RPC (SECURITY INVOKER)
-- 2. Adds LWW delta-sync updated_at indexes for fast multi-device pulls
-- 3. Adds atomic workspace ownership transfer RPC before account deletion
-- 4. Adds RLS-safe recurring_rules soft-delete flag & updated_at sync support
-- =============================================================================

alter table public.recurring_rules
  add column if not exists is_deleted boolean not null default false;

-- Fast delta-sync indexes for multi-device Last-Write-Wins queries
create index if not exists idx_workspaces_updated_at on public.workspaces(updated_at);
create index if not exists idx_accounts_ws_updated on public.accounts(workspace_id, updated_at);
create index if not exists idx_je_ws_updated on public.journal_entries(workspace_id, updated_at);
create index if not exists idx_budgets_ws_updated on public.budgets(workspace_id, updated_at);
create index if not exists idx_goals_ws_updated on public.savings_goals(workspace_id, updated_at);
create index if not exists idx_bills_ws_updated on public.bills_debts(workspace_id, updated_at);
create index if not exists idx_inv_ws_updated on public.investments(workspace_id, updated_at);
create index if not exists idx_rec_ws_updated on public.recurring_rules(workspace_id, updated_at);

-- Server-side SHA-256 audit chain integrity check (matches Rust & Kotlin DoubleEntryEngine)
create or replace function public.verify_workspace_audit_chain(p_workspace_id text)
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_rec record;
  v_expected_prev text := repeat('0', 64);
  v_recomputed text;
  v_checked int := 0;
begin
  if (select auth.uid()) is null then
    raise exception 'Authentication required';
  end if;

  for v_rec in
    select entry_id, action, actor_member_id, summary, timestamp_millis, previous_hash, record_hash
    from public.audit_logs
    where workspace_id = p_workspace_id
    order by timestamp_millis asc, id asc
  loop
    v_checked := v_checked + 1;
    if v_rec.previous_hash <> v_expected_prev then
      return jsonb_build_object(
        'valid', false,
        'checkedCount', v_checked,
        'brokenAtEntryId', v_rec.entry_id,
        'reason', 'previous_hash mismatch'
      );
    end if;

    v_recomputed := encode(
      extensions.digest(
        v_rec.previous_hash || '|' || v_rec.entry_id || '|' || v_rec.action || '|' ||
        v_rec.actor_member_id || '|' || v_rec.summary || '|' || v_rec.timestamp_millis::text,
        'sha256'
      ),
      'hex'
    );

    if v_recomputed <> v_rec.record_hash then
      return jsonb_build_object(
        'valid', false,
        'checkedCount', v_checked,
        'brokenAtEntryId', v_rec.entry_id,
        'reason', 'record_hash mismatch'
      );
    end if;

    v_expected_prev := v_rec.record_hash;
  end loop;

  return jsonb_build_object('valid', true, 'checkedCount', v_checked);
end;
$$;

revoke execute on function public.verify_workspace_audit_chain(text) from public, anon;
grant execute on function public.verify_workspace_audit_chain(text) to authenticated;

-- Atomic workspace ownership transfer so deleting an OWNER account doesn't wipe shared family data
create or replace function public.transfer_workspace_ownership(
  p_workspace_id text,
  p_new_owner_member_id text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_target record;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  if not (
    private.has_workspace_role(p_workspace_id, array['OWNER'])
    or private.is_workspace_creator(p_workspace_id)
  ) then
    raise exception 'Only the workspace OWNER can transfer ownership';
  end if;

  select * into v_target
  from public.workspace_members
  where id = p_new_owner_member_id
    and workspace_id = p_workspace_id
    and is_active = true
    and user_id is not null;

  if not found then
    raise exception 'Target member must be an active authenticated member of this workspace';
  end if;

  update public.workspace_members
  set role = 'OWNER', updated_at = now()
  where id = v_target.id;

  update public.workspace_members
  set role = 'ADMIN', updated_at = now()
  where workspace_id = p_workspace_id
    and user_id = v_uid
    and role = 'OWNER'
    and id <> v_target.id;

  update public.workspaces
  set created_by = v_target.user_id, updated_at = now()
  where id = p_workspace_id;

  return jsonb_build_object(
    'workspace_id', p_workspace_id,
    'new_owner_member_id', v_target.id,
    'new_owner_user_id', v_target.user_id
  );
end;
$$;

revoke execute on function public.transfer_workspace_ownership(text, text) from public, anon;
grant execute on function public.transfer_workspace_ownership(text, text) to authenticated;

-- Include recurring_rules in Realtime publication for live household sync
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'recurring_rules'
  ) then
    alter publication supabase_realtime add table public.recurring_rules;
  end if;
end $$;
