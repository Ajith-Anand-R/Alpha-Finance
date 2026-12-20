revoke execute on function public.has_workspace_role(text, text[]) from anon, public;
grant execute on function public.has_workspace_role(text, text[]) to authenticated;

revoke execute on function public.is_workspace_creator(text) from anon, public;
grant execute on function public.is_workspace_creator(text) to authenticated;

revoke execute on function public.assert_journal_entry_balanced(text) from anon, public;
grant execute on function public.assert_journal_entry_balanced(text) to authenticated;

create index if not exists idx_workspaces_created_by on public.workspaces(created_by);
