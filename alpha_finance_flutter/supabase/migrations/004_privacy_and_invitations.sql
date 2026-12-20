-- =============================================================================
-- Alpha Finance — Granular Privacy Controls & Invitation Membership (004)
-- Enforces strict row-level privacy: even Family OWNER/ADMIN CANNOT bypass
-- another user's PRIVATE or unshared SELECTIVE records!
-- Also fixes the PostgreSQL permissive `FOR ALL` policy OR-bypass by splitting
-- write policies into explicit INSERT / UPDATE / DELETE policies.
-- =============================================================================

alter table public.accounts
  add column if not exists owner_user_id uuid references auth.users(id) on delete set null,
  add column if not exists visibility text not null default 'FULLY_SHARED'
    check (visibility in ('FULLY_SHARED','AMOUNT_ONLY','SUMMARY_ONLY','PRIVATE','SELECTIVE')),
  add column if not exists shared_with_user_ids text[] not null default '{}';

alter table public.journal_entries
  add column if not exists owner_user_id uuid references auth.users(id) on delete set null,
  add column if not exists visibility text not null default 'FULLY_SHARED'
    check (visibility in ('FULLY_SHARED','AMOUNT_ONLY','SUMMARY_ONLY','PRIVATE','SELECTIVE')),
  add column if not exists shared_with_user_ids text[] not null default '{}';

alter table public.investments
  add column if not exists owner_user_id uuid references auth.users(id) on delete set null,
  add column if not exists visibility text not null default 'FULLY_SHARED'
    check (visibility in ('FULLY_SHARED','AMOUNT_ONLY','SUMMARY_ONLY','PRIVATE','SELECTIVE')),
  add column if not exists shared_with_user_ids text[] not null default '{}';

-- Strict privacy-aware access check: OWNER/ADMIN of a family CANNOT see another user's PRIVATE row!
-- Uses SECURITY INVOKER so it delegates cleanly to the hardened role-check helpers without extra privilege.
create or replace function public.can_view_private_record(
  ws_id text,
  owner_uid uuid,
  vis text,
  shared_ids text[]
)
returns boolean
language sql
stable
security invoker
set search_path = public
as $$
  select
    (owner_uid = (select auth.uid()))
    or (
      (public.has_workspace_role(ws_id, array['OWNER','ADMIN','EDITOR','VIEWER']) or public.is_workspace_creator(ws_id))
      and (
        owner_uid is null
        or vis in ('FULLY_SHARED', 'AMOUNT_ONLY', 'SUMMARY_ONLY')
        or (vis = 'SELECTIVE' and (select auth.uid())::text = any(shared_ids))
      )
    );
$$;

revoke execute on function public.can_view_private_record(text, uuid, text, text[]) from anon, public;
grant execute on function public.can_view_private_record(text, uuid, text, text[]) to authenticated;

-- Upgrade SELECT policies AND replace permissive `FOR ALL` write policies with
-- explicit INSERT / UPDATE / DELETE policies so PostgreSQL cannot OR-bypass SELECT!
drop policy if exists "accounts_select" on public.accounts;
drop policy if exists "accounts_write" on public.accounts;
create policy "accounts_select" on public.accounts for select to authenticated
  using (public.can_view_private_record(workspace_id, owner_user_id, visibility, shared_with_user_ids));
create policy "accounts_insert" on public.accounts for insert to authenticated
  with check (
    (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id))
    and (owner_user_id is null or owner_user_id = (select auth.uid()))
  );
create policy "accounts_update" on public.accounts for update to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  )
  with check (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  );
create policy "accounts_delete" on public.accounts for delete to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and public.has_workspace_role(workspace_id, array['OWNER','ADMIN']))
  );

drop policy if exists "je_select" on public.journal_entries;
drop policy if exists "je_write" on public.journal_entries;
create policy "je_select" on public.journal_entries for select to authenticated
  using (public.can_view_private_record(workspace_id, owner_user_id, visibility, shared_with_user_ids));
create policy "je_insert" on public.journal_entries for insert to authenticated
  with check (
    (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id))
    and (owner_user_id is null or owner_user_id = (select auth.uid()))
  );
create policy "je_update" on public.journal_entries for update to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  )
  with check (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  );
create policy "je_delete" on public.journal_entries for delete to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and public.has_workspace_role(workspace_id, array['OWNER','ADMIN']))
  );

drop policy if exists "jl_select" on public.journal_lines;
drop policy if exists "jl_write" on public.journal_lines;
create policy "jl_select" on public.journal_lines for select to authenticated
  using (
    exists (
      select 1 from public.journal_entries je
      where je.id = entry_id
        and public.can_view_private_record(je.workspace_id, je.owner_user_id, je.visibility, je.shared_with_user_ids)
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
          or (je.owner_user_id is null and (public.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(je.workspace_id)))
          or (je.visibility = 'FULLY_SHARED' and public.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']))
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
          or (je.owner_user_id is null and (public.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(je.workspace_id)))
          or (je.visibility = 'FULLY_SHARED' and public.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']))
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
          or (je.owner_user_id is null and (public.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(je.workspace_id)))
          or (je.visibility = 'FULLY_SHARED' and public.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']))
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
          or (je.owner_user_id is null and (public.has_workspace_role(je.workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(je.workspace_id)))
          or (je.visibility = 'FULLY_SHARED' and public.has_workspace_role(je.workspace_id, array['OWNER','ADMIN']))
        )
    )
  );

drop policy if exists "inv_select" on public.investments;
drop policy if exists "inv_write" on public.investments;
create policy "inv_select" on public.investments for select to authenticated
  using (public.can_view_private_record(workspace_id, owner_user_id, visibility, shared_with_user_ids));
create policy "inv_insert" on public.investments for insert to authenticated
  with check (
    (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id))
    and (owner_user_id is null or owner_user_id = (select auth.uid()))
  );
create policy "inv_update" on public.investments for update to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  )
  with check (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']))
  );
create policy "inv_delete" on public.investments for delete to authenticated
  using (
    (owner_user_id = (select auth.uid()))
    or (owner_user_id is null and (public.has_workspace_role(workspace_id, array['OWNER','ADMIN','EDITOR']) or public.is_workspace_creator(workspace_id)))
    or (visibility = 'FULLY_SHARED' and public.has_workspace_role(workspace_id, array['OWNER','ADMIN']))
  );

-- Invitation-based household membership (stores ONLY SHA-256 hash of invite token!)
create table if not exists public.workspace_invitations (
  id text primary key,
  workspace_id text not null references public.workspaces(id) on delete cascade,
  invited_email text not null,
  role text not null check (role in ('ADMIN', 'EDITOR', 'VIEWER')),
  token_hash text not null unique,
  status text not null default 'PENDING' check (status in ('PENDING', 'ACCEPTED', 'REVOKED')),
  created_by uuid not null references auth.users(id) on delete cascade,
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_ws_invites_ws on public.workspace_invitations(workspace_id);
alter table public.workspace_invitations enable row level security;
revoke all on public.workspace_invitations from anon;

drop policy if exists "invites_select" on public.workspace_invitations;
drop policy if exists "invites_write" on public.workspace_invitations;
create policy "invites_select" on public.workspace_invitations for select to authenticated
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or created_by = (select auth.uid()));
create policy "invites_insert" on public.workspace_invitations for insert to authenticated
  with check (
    (public.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or created_by = (select auth.uid()))
    and created_by = (select auth.uid())
  );
create policy "invites_update" on public.workspace_invitations for update to authenticated
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or created_by = (select auth.uid()))
  with check (public.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or created_by = (select auth.uid()));
create policy "invites_delete" on public.workspace_invitations for delete to authenticated
  using (public.has_workspace_role(workspace_id, array['OWNER','ADMIN']) or created_by = (select auth.uid()));

-- Harden helper event trigger against direct REST calls
revoke execute on function public.rls_auto_enable() from anon, authenticated, public;
