-- Devolve apenas se cada resposta enviada está correta, sem expor o gabarito.
-- Executar após supabase-migration-module-assessment-required.sql
begin;

drop function if exists public.validate_module_assessment();
create function public.validate_module_assessment()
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
    if question ? 'explanation' and (
      jsonb_typeof(question->'explanation') is distinct from 'string'
      or length(question->>'explanation') > 1000
    ) then
      raise exception 'A explicação da questão é inválida.';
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

drop function if exists public.get_module_assessment(text);
create function public.get_module_assessment(p_module_id text)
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
  select jsonb_agg(jsonb_build_object(
    'prompt', q.value->'prompt',
    'options', q.value->'options'
  ) order by q.ordinality)
    into visible_questions from jsonb_array_elements(assessment.questions) with ordinality q;
  return jsonb_build_object('title', assessment.title, 'questions', visible_questions);
end;
$$;
revoke all on function public.get_module_assessment(text) from public, anon;
grant execute on function public.get_module_assessment(text) to authenticated;

drop function if exists public.check_module_assessment_answer(text, integer, integer);
create or replace function public.check_module_assessment_answer(
  p_module_id text,
  p_question_index integer,
  p_answer integer
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  assessment public.module_assessments;
  question jsonb;
begin
  assessment := public.require_assessment_ready(p_module_id);
  if p_question_index is null or p_question_index < 0
    or p_question_index >= jsonb_array_length(assessment.questions) then
    raise exception 'Questão inválida.';
  end if;
  question := assessment.questions->p_question_index;
  if p_answer is null or p_answer < 0 or p_answer >= jsonb_array_length(question->'options') then
    raise exception 'Selecione uma alternativa válida.';
  end if;
  return jsonb_build_object(
    'correct', question->'correct' = to_jsonb(p_answer),
    'explanation', case
      when question->'correct' = to_jsonb(p_answer) then ''
      else coalesce(nullif(btrim(question->>'explanation'), ''), 'Revise o conteúdo do módulo antes de tentar novamente.')
    end
  );
end;
$$;
revoke all on function public.check_module_assessment_answer(text, integer, integer) from public, anon;
grant execute on function public.check_module_assessment_answer(text, integer, integer) to authenticated;

drop function if exists public.submit_module_assessment(text, jsonb);
create function public.submit_module_assessment(p_module_id text, p_answers jsonb)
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
  question_results jsonb := '[]'::jsonb;
begin
  if auth.uid() is null then raise exception 'Sessão inválida.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(auth.uid()::text));
  assessment := public.require_assessment_ready(p_module_id);
  total := jsonb_array_length(assessment.questions);
  if jsonb_typeof(p_answers) is distinct from 'array' or jsonb_array_length(p_answers) <> total then
    raise exception 'Responda a todas as questões.';
  end if;
  for question in
    select q.value
    from jsonb_array_elements(assessment.questions) with ordinality as q(value, ordinality)
    order by q.ordinality
  loop
    answer := p_answers->position;
    if jsonb_typeof(answer) is distinct from 'number' or answer::text !~ '^[0-5]$'
      or (answer::text)::integer >= jsonb_array_length(question->'options') then
      raise exception 'Selecione uma alternativa válida em cada questão.';
    end if;
    if answer = question->'correct' then correct_count := correct_count + 1; end if;
    question_results := question_results || jsonb_build_array(answer = question->'correct');
    position := position + 1;
  end loop;
  if correct_count = total then
    insert into public.module_assessment_passes (user_id, module_id)
      values (auth.uid(), p_module_id) on conflict (user_id, module_id) do nothing;
  end if;
  return jsonb_build_object(
    'correct', correct_count,
    'total', total,
    'passed', correct_count = total,
    'question_results', question_results
  );
end;
$$;
revoke all on function public.submit_module_assessment(text, jsonb) from public, anon;
grant execute on function public.submit_module_assessment(text, jsonb) to authenticated;

commit;
