-- Avaliações opcionais por módulo. Execute após as migrações de progresso e vídeo.
create table if not exists public.module_assessments (
  module_id text primary key references public.course_modules (id) on delete cascade,
  title text not null check (length(btrim(title)) between 1 and 120),
  questions jsonb not null
);

create table if not exists public.module_assessment_passes (
  user_id uuid not null references auth.users (id) on delete cascade,
  module_id text not null references public.module_assessments (module_id) on delete cascade,
  passed_at timestamptz not null default now(),
  primary key (user_id, module_id)
);

alter table public.module_assessments enable row level security;
alter table public.module_assessment_passes enable row level security;
drop policy if exists "module_assessments_admin" on public.module_assessments;
create policy "module_assessments_admin" on public.module_assessments
  for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());
revoke all on public.module_assessments from public, anon, authenticated;
revoke all on public.module_assessment_passes from public, anon, authenticated;
grant select, insert, update, delete on public.module_assessments to authenticated;

create or replace function public.validate_module_assessment()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  question jsonb;
  option_value jsonb;
  correct_text text;
begin
  if jsonb_typeof(new.questions) is distinct from 'array' then
    raise exception 'As questões devem formar uma lista.';
  end if;
  if jsonb_array_length(new.questions) not between 1 and 50 then
    raise exception 'A avaliação deve ter de 1 a 50 questões.';
  end if;
  for question in select value from jsonb_array_elements(new.questions) loop
    if jsonb_typeof(question) is distinct from 'object'
      or jsonb_typeof(question->'prompt') is distinct from 'string'
      or length(btrim(question->>'prompt')) not between 1 and 500
      or jsonb_typeof(question->'options') is distinct from 'array'
      or jsonb_typeof(question->'correct') is distinct from 'number' then
      raise exception 'Questão inválida.';
    end if;
    if jsonb_array_length(question->'options') not between 2 and 6 then
      raise exception 'Cada questão deve ter de 2 a 6 alternativas.';
    end if;
    for option_value in select value from jsonb_array_elements(question->'options') loop
      if jsonb_typeof(option_value) is distinct from 'string'
        or length(btrim(option_value #>> '{}')) not between 1 and 300 then
        raise exception 'Alternativa inválida.';
      end if;
    end loop;
    correct_text := question->>'correct';
    if correct_text !~ '^[0-5]$' or correct_text::integer >= jsonb_array_length(question->'options') then
      raise exception 'Selecione uma resposta correta para cada questão.';
    end if;
  end loop;
  return new;
end;
$$;
drop trigger if exists validate_module_assessment on public.module_assessments;
create trigger validate_module_assessment before insert or update on public.module_assessments
  for each row execute function public.validate_module_assessment();

-- Apenas metadados e aprovação são visíveis aos alunos; o gabarito permanece no servidor.
create or replace function public.list_module_assessments()
returns table (module_id text, title text, passed boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select a.module_id, a.title, p.user_id is not null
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

create or replace function public.require_assessment_ready(p_module_id text)
returns public.module_assessments
language plpgsql
security definer
set search_path = ''
as $$
declare
  assessment public.module_assessments;
  module_course text;
  saved jsonb;
begin
  if auth.uid() is null or public.current_app_role() is null then
    raise exception 'Sessão inválida.';
  end if;
  select a.* into assessment from public.module_assessments a where a.module_id = p_module_id;
  if not found then raise exception 'Avaliação indisponível.'; end if;
  select m.course_id into module_course from public.course_modules m where m.id = p_module_id;
  if not found or not (public.is_app_admin() or exists (
    select 1 from public.sector_assignments s
    where s.sector_id = public.current_app_sector() and module_course = any(s.platform_ids)
  )) then
    raise exception 'Avaliação indisponível.';
  end if;
  select completed into saved from public.learning_progress where user_id = auth.uid();
  if not exists (select 1 from public.course_materials where module_id = p_module_id)
    or exists (
      select 1 from public.course_materials material
      where material.module_id = p_module_id
        and (coalesce(saved, '{}'::jsonb) ->> ('[' || to_json(material.course_id)::text || ',' || to_json(material.id)::text || ']'))
          is distinct from 'true'
    ) then
    raise exception 'Conclua todos os conteúdos do módulo antes da avaliação.';
  end if;
  return assessment;
end;
$$;

create or replace function public.get_module_assessment(p_module_id text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  assessment public.module_assessments;
  visible_questions jsonb;
begin
  assessment := public.require_assessment_ready(p_module_id);
  select jsonb_agg(jsonb_build_object('prompt', q.value->'prompt', 'options', q.value->'options') order by q.ordinality)
    into visible_questions from jsonb_array_elements(assessment.questions) with ordinality q;
  return jsonb_build_object('title', assessment.title, 'questions', visible_questions);
end;
$$;

create or replace function public.submit_module_assessment(p_module_id text, p_answers jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  assessment public.module_assessments;
  question jsonb;
  answer jsonb;
  position integer := 0;
  correct_count integer := 0;
  total integer;
begin
  if auth.uid() is null then raise exception 'Sessão inválida.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(auth.uid()::text));
  assessment := public.require_assessment_ready(p_module_id);
  total := jsonb_array_length(assessment.questions);
  if jsonb_typeof(p_answers) is distinct from 'array' or jsonb_array_length(p_answers) <> total then
    raise exception 'Responda a todas as questões.';
  end if;
  for question in select value from jsonb_array_elements(assessment.questions) loop
    answer := p_answers->position;
    if jsonb_typeof(answer) is distinct from 'number' or answer::text !~ '^[0-5]$'
      or (answer::text)::integer >= jsonb_array_length(question->'options') then
      raise exception 'Selecione uma alternativa válida em cada questão.';
    end if;
    if answer = question->'correct' then correct_count := correct_count + 1; end if;
    position := position + 1;
  end loop;
  if correct_count = total then
    insert into public.module_assessment_passes (user_id, module_id)
      values (auth.uid(), p_module_id) on conflict (user_id, module_id) do nothing;
  end if;
  return jsonb_build_object('correct', correct_count, 'total', total, 'passed', correct_count = total);
end;
$$;

revoke all on function public.require_assessment_ready(text) from public, anon, authenticated;
revoke all on function public.list_module_assessments() from public, anon;
revoke all on function public.get_module_assessment(text) from public, anon;
revoke all on function public.submit_module_assessment(text, jsonb) from public, anon;
grant execute on function public.list_module_assessments() to authenticated;
grant execute on function public.get_module_assessment(text) to authenticated;
grant execute on function public.submit_module_assessment(text, jsonb) to authenticated;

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
  delete from public.module_assessment_passes where user_id = current_user_id;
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
