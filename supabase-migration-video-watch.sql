-- Trechos assistidos por usuário e vídeo, enviados de forma idempotente.
create table if not exists public.learning_video_segments (
  event_id uuid primary key references public.learning_progress_events (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  video_key text not null,
  start_seconds double precision not null,
  end_seconds double precision not null
);
create index if not exists learning_video_segments_user_video_idx
  on public.learning_video_segments (user_id, video_key);
alter table public.learning_video_segments enable row level security;

drop function if exists public.record_learning_progress(uuid, double precision, text);

create or replace function public.record_learning_progress(
  event_id uuid, seconds_watched double precision, content_key text,
  video_key text, video_start double precision, video_end double precision,
  video_duration double precision, video_finished boolean
)
returns public.learning_progress
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := auth.uid();
  inserted_id uuid;
  covered_seconds double precision;
  result public.learning_progress;
begin
  if current_user_id is null or event_id is null
    or seconds_watched is null or seconds_watched < 0 or seconds_watched > 300
    or seconds_watched = 'NaN'::double precision
    or (content_key is not null and length(content_key) > 500)
    or (video_key is not null and (length(video_key) > 5000 or content_key is null))
    or video_finished is null
    or (video_key is null and (video_start is not null or video_end is not null
      or video_duration is not null or video_finished))
    or (video_key is not null and not video_finished and
      (video_start is null or video_end is null or video_start < 0 or video_end <= video_start
       or video_end > 604800 or video_start = 'NaN'::double precision or video_end = 'NaN'::double precision))
    or (video_finished and (video_duration is null or video_duration <= 0 or video_duration > 604800
      or video_duration = 'NaN'::double precision or video_start is not null or video_end is not null)) then
    raise exception 'Dados de progresso inválidos';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(current_user_id::text));
  insert into public.learning_progress (user_id) values (current_user_id)
    on conflict (user_id) do nothing;
  insert into public.learning_progress_events (id, user_id)
    values (event_id, current_user_id)
    on conflict (id) do nothing returning id into inserted_id;
  if inserted_id is not null then
    if video_key is not null and not video_finished then
      insert into public.learning_video_segments (event_id, user_id, video_key, start_seconds, end_seconds)
        values (event_id, current_user_id, video_key, video_start, video_end);
    end if;
    if video_finished then
      select coalesce(sum(upper(segment) - lower(segment)), 0)::double precision
        into covered_seconds
        from unnest(coalesce((
          select range_agg(numrange(start_seconds::numeric, least(end_seconds, video_duration)::numeric, '[)'))
          from public.learning_video_segments
          where user_id = current_user_id and learning_video_segments.video_key = record_learning_progress.video_key
            and start_seconds < video_duration
        ), '{}'::nummultirange)) as segment;
    end if;
    update public.learning_progress
      set watched_seconds = watched_seconds + seconds_watched,
          completed = case
            when content_key is not null and (video_key is null or (video_finished and covered_seconds >= video_duration * 0.95))
              then completed || jsonb_build_object(content_key, true)
            else completed end
      where user_id = current_user_id;
  end if;
  select * into result from public.learning_progress where user_id = current_user_id;
  return result;
end;
$$;
revoke all on function public.record_learning_progress(uuid, double precision, text, text, double precision, double precision, double precision, boolean) from public;
grant execute on function public.record_learning_progress(uuid, double precision, text, text, double precision, double precision, double precision, boolean) to authenticated;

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
  delete from public.learning_video_segments where user_id = current_user_id;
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
