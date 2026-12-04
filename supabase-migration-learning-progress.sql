-- Progresso de aprendizagem individual, separado das demais preferências.
create table if not exists public.learning_progress (
  user_id uuid primary key references auth.users (id) on delete cascade,
  watched_seconds double precision not null default 0,
  completed jsonb not null default '{}'::jsonb
);

create table if not exists public.learning_progress_events (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade
);

alter table public.learning_progress enable row level security;
alter table public.learning_progress_events enable row level security;
drop policy if exists "learning_progress_read_self" on public.learning_progress;
create policy "learning_progress_read_self" on public.learning_progress
  for select to authenticated using (user_id = (select auth.uid()));
grant select on public.learning_progress to authenticated;

create or replace function public.record_learning_progress(
  event_id uuid, seconds_watched double precision, content_key text
)
returns public.learning_progress
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := auth.uid();
  inserted_id uuid;
  result public.learning_progress;
begin
  if current_user_id is null or event_id is null
    or seconds_watched is null or seconds_watched < 0 or seconds_watched > 300
    or seconds_watched = 'NaN'::double precision
    or (content_key is not null and length(content_key) > 500) then
    raise exception 'Dados de progresso inválidos';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(current_user_id::text));
  insert into public.learning_progress (user_id) values (current_user_id)
    on conflict (user_id) do nothing;
  insert into public.learning_progress_events (id, user_id)
    values (event_id, current_user_id)
    on conflict (id) do nothing returning id into inserted_id;
  if inserted_id is not null then
    update public.learning_progress
      set watched_seconds = watched_seconds + seconds_watched,
          completed = case when content_key is null then completed
            else completed || jsonb_build_object(content_key, true) end
      where user_id = current_user_id;
  end if;
  select * into result from public.learning_progress where user_id = current_user_id;
  return result;
end;
$$;
revoke all on function public.record_learning_progress(uuid, double precision, text) from public;
grant execute on function public.record_learning_progress(uuid, double precision, text) to authenticated;

create or replace function public.clear_learning_progress()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := auth.uid();
begin
  if current_user_id is null then raise exception 'Sessão inválida'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(current_user_id::text));
  delete from public.learning_progress where user_id = current_user_id;
  update public.user_state
    set progress = '{"tasks":[],"completedCourses":[]}'::jsonb,
        video_progress = '{}'::jsonb,
        updated_at = now()
    where user_id = current_user_id;
end;
$$;
revoke all on function public.clear_learning_progress() from public;
grant execute on function public.clear_learning_progress() to authenticated;
