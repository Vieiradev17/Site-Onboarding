-- Execute após as migrações de avaliações e de feedback.
begin;

alter table public.module_assessments
  add column if not exists required boolean not null default true;

drop function if exists public.list_module_assessments();
create function public.list_module_assessments()
returns table (module_id text, title text, passed boolean, required boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select a.module_id, a.title, p.user_id is not null, a.required
  from public.module_assessments a
  join public.course_modules m on m.id = a.module_id
  left join public.module_assessment_passes p on p.module_id = a.module_id and p.user_id = auth.uid()
  where public.current_app_role() is not null
    and (public.is_app_admin() or exists (
      select 1 from public.sector_assignments s
      where s.sector_id = public.current_app_sector() and m.course_id = any(s.platform_ids)
    ))
  order by a.module_id;
$$;

revoke all on function public.list_module_assessments() from public, anon;
grant execute on function public.list_module_assessments() to authenticated;

commit;
