-- Physik-Probetest: Klassen, Kinder und Ergebnisse.
-- Eine Klasse ist eine Zeile in "families" mit dem Klassennamen als Code (z. B. 2B).
-- Kinder melden sich nur mit ihrem Namen an (login). Die Admin-Ansicht verlangt die PIN der Klasse.
-- Klasse anlegen (einmal, im SQL Editor, PIN selbst wählen):
--   insert into public.families (code, pin_hash) values ('2B', extensions.crypt('123456', extensions.gen_salt('bf', 8)));
-- Einmal im Supabase-Projekt unter "SQL Editor" ausführen. Mehrfaches Ausführen schadet nicht.
--
-- Sicherheit: Die Tabellen sind von außen gar nicht lesbar (Row Level Security ohne Regeln).
-- Die App kommt nur über die Funktionen unten an Daten und braucht dafür den Familiencode.
-- Die Eltern-Ansicht verlangt zusätzlich die Eltern-PIN.

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

create table if not exists public.families (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  pin_hash text not null,
  pin_fails int not null default 0,
  locked_until timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.children (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families on delete cascade,
  name text not null,
  state jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique (family_id, name)
);

create table if not exists public.attempts (
  id uuid primary key default gen_random_uuid(),
  child_id uuid not null references public.children on delete cascade,
  taken_at timestamptz not null default now(),
  counted numeric not null,
  max_points numeric not null,
  grade text not null,
  right_count int not null,
  total int not null,
  seconds int not null,
  detail jsonb not null default '[]'::jsonb
);
create index if not exists attempts_child_idx on public.attempts (child_id, taken_at desc);
-- Zu welchem Test ein Ergebnis gehört. Leer heißt: der erste Test (physik-test-1).
alter table public.attempts add column if not exists test text;

alter table public.families enable row level security;
alter table public.children enable row level security;
alter table public.attempts enable row level security;

-- Hilfsfunktionen (nicht von außen aufrufbar)

create or replace function public._clean_code(p_code text) returns text
language sql immutable as $$ select upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g')) $$;

create or replace function public._family(p_code text) returns uuid
language sql stable security definer set search_path = public as
$$ select id from families where code = _clean_code(p_code) $$;

create or replace function public._child(p_code text, p_child uuid) returns uuid
language sql stable security definer set search_path = public as
$$ select c.id from children c join families f on f.id = c.family_id where f.code = _clean_code(p_code) and c.id = p_child $$;

-- Prüft die Eltern-PIN. Nach 5 Fehlversuchen ist die Familie 15 Minuten gesperrt.
-- Rückgabe: null = in Ordnung, sonst der Fehlername.
create or replace function public._check_pin(p_code text, p_pin text) returns text
language plpgsql security definer set search_path = public, extensions as $$
declare f families;
begin
  select * into f from families where code = _clean_code(p_code);
  if not found then return 'unknown_family'; end if;
  if f.locked_until is not null and f.locked_until > now() then return 'locked'; end if;
  if f.pin_hash = crypt(coalesce(p_pin, ''), f.pin_hash) then
    update families set pin_fails = 0, locked_until = null where id = f.id;
    return null;
  end if;
  update families set pin_fails = case when pin_fails >= 4 then 0 else pin_fails + 1 end,
    locked_until = case when pin_fails >= 4 then now() + interval '15 minutes' else null end
  where id = f.id;
  return 'wrong_pin';
end $$;

-- Funktionen für die App

create or replace function public.create_family(p_pin text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; v_code text; bytes bytea;
begin
  if p_pin is null or p_pin !~ '^[0-9]{4,8}$' then return jsonb_build_object('error', 'bad_pin'); end if;
  loop
    bytes := gen_random_bytes(12);
    v_code := '';
    for i in 0..11 loop v_code := v_code || substr(alphabet, (get_byte(bytes, i) % 32) + 1, 1); end loop;
    begin
      insert into families (code, pin_hash) values (v_code, crypt(p_pin, gen_salt('bf', 8)));
      exit;
    exception when unique_violation then null;
    end;
  end loop;
  return jsonb_build_object('code', v_code);
end $$;

create or replace function public.family_children(p_code text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare fid uuid := _family(p_code);
begin
  if fid is null then return jsonb_build_object('error', 'unknown_family'); end if;
  return jsonb_build_object('children', coalesce((
    select jsonb_agg(jsonb_build_object('id', id, 'name', name) order by created_at) from children where family_id = fid), '[]'::jsonb));
end $$;

create or replace function public.add_child(p_code text, p_name text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare fid uuid := _family(p_code); v_name text := btrim(coalesce(p_name, '')); v_id uuid;
begin
  if fid is null then return jsonb_build_object('error', 'unknown_family'); end if;
  if char_length(v_name) < 1 or char_length(v_name) > 30 then return jsonb_build_object('error', 'bad_name'); end if;
  if (select count(*) from children where family_id = fid) >= 10 then return jsonb_build_object('error', 'too_many'); end if;
  if exists (select 1 from children where family_id = fid and lower(name) = lower(v_name)) then return jsonb_build_object('error', 'name_taken'); end if;
  insert into children (family_id, name) values (fid, v_name) returning id into v_id;
  return jsonb_build_object('id', v_id, 'name', v_name);
end $$;

create or replace function public.load_state(p_code text, p_child uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare cid uuid := _child(p_code, p_child);
begin
  if cid is null then return jsonb_build_object('error', 'unknown_child'); end if;
  return (select jsonb_build_object('state', state, 'updated_at', updated_at) from children where id = cid);
end $$;

create or replace function public.save_state(p_code text, p_child uuid, p_state jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare cid uuid := _child(p_code, p_child);
begin
  if cid is null then return jsonb_build_object('error', 'unknown_child'); end if;
  if p_state is null or jsonb_typeof(p_state) <> 'object' or octet_length(p_state::text) > 400000 then return jsonb_build_object('error', 'bad_state'); end if;
  update children set state = p_state, updated_at = now() where id = cid;
  return jsonb_build_object('ok', true);
end $$;

create or replace function public.add_attempt(p_code text, p_child uuid, p_attempt jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare cid uuid := _child(p_code, p_child);
begin
  if cid is null then return jsonb_build_object('error', 'unknown_child'); end if;
  if p_attempt is null or octet_length(p_attempt::text) > 60000 then return jsonb_build_object('error', 'bad_attempt'); end if;
  insert into attempts (child_id, test, counted, max_points, grade, right_count, total, seconds, detail)
  values (cid, left(p_attempt->>'test', 60), (p_attempt->>'counted')::numeric, (p_attempt->>'max')::numeric, left(p_attempt->>'grade', 20),
          (p_attempt->>'right')::int, (p_attempt->>'total')::int, (p_attempt->>'seconds')::int, coalesce(p_attempt->'detail', '[]'::jsonb));
  delete from attempts where child_id = cid and id not in (select id from attempts where child_id = cid order by taken_at desc limit 200);
  return jsonb_build_object('ok', true);
exception when others then
  return jsonb_build_object('error', 'bad_attempt');
end $$;

-- Eltern-Ansicht: alle Kinder mit Lernstand und Testergebnissen.
create or replace function public.parent_overview(p_code text, p_pin text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare err text := _check_pin(p_code, p_pin); fid uuid;
begin
  if err is not null then return jsonb_build_object('error', err); end if;
  fid := _family(p_code);
  return jsonb_build_object('children', coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', c.id, 'name', c.name, 'updated_at', c.updated_at,
      'progress', coalesce(c.state->'progress', '{}'::jsonb),
      'tests', coalesce(c.state->'tests', '{}'::jsonb),
      'correct', coalesce((c.state->'newton'->>'correct')::int, 0),
      'attempts', coalesce((select jsonb_agg(jsonb_build_object(
          'taken_at', a.taken_at, 'test', a.test, 'counted', a.counted, 'max', a.max_points, 'grade', a.grade,
          'right', a.right_count, 'total', a.total, 'seconds', a.seconds, 'detail', a.detail) order by a.taken_at desc)
        from attempts a where a.child_id = c.id), '[]'::jsonb)) order by c.created_at)
    from children c where c.family_id = fid), '[]'::jsonb));
end $$;

-- Anmeldung mit Namen: legt das Kind beim ersten Mal an, danach findet es denselben Eintrag wieder.
create or replace function public.login(p_code text, p_name text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare fid uuid := _family(p_code); v_name text := regexp_replace(btrim(coalesce(p_name, '')), '\s+', ' ', 'g'); c children;
begin
  if fid is null then return jsonb_build_object('error', 'unknown_family'); end if;
  if char_length(v_name) < 1 or char_length(v_name) > 30 then return jsonb_build_object('error', 'bad_name'); end if;
  select * into c from children where family_id = fid and lower(name) = lower(v_name);
  if found then return jsonb_build_object('id', c.id, 'name', c.name, 'created', false); end if;
  if (select count(*) from children where family_id = fid) >= 60 then return jsonb_build_object('error', 'too_many'); end if;
  insert into children (family_id, name) values (fid, v_name) returning * into c;
  return jsonb_build_object('id', c.id, 'name', c.name, 'created', true);
exception when unique_violation then
  select * into c from children where family_id = fid and lower(name) = lower(v_name);
  return jsonb_build_object('id', c.id, 'name', c.name, 'created', false);
end $$;

create or replace function public.remove_child(p_code text, p_pin text, p_child uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare err text := _check_pin(p_code, p_pin);
begin
  if err is not null then return jsonb_build_object('error', err); end if;
  delete from children where id = _child(p_code, p_child);
  return jsonb_build_object('ok', true);
end $$;

create or replace function public.delete_family(p_code text, p_pin text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare err text := _check_pin(p_code, p_pin);
begin
  if err is not null then return jsonb_build_object('error', err); end if;
  delete from families where id = _family(p_code);
  return jsonb_build_object('ok', true);
end $$;

-- KI-Bewertung von Freitext: prüft Klasse und Kind und zählt mit. Höchstens 200 Bewertungen pro Kind und Tag.
create table if not exists public.grade_usage (
  child_id uuid not null references public.children(id) on delete cascade,
  day date not null default current_date,
  n int not null default 0,
  primary key (child_id, day)
);
alter table public.grade_usage enable row level security;

create or replace function public.grade_ticket(p_code text, p_child uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare cid uuid := _child(p_code, p_child); v_n int;
begin
  if cid is null then return jsonb_build_object('error', 'unknown_child'); end if;
  insert into grade_usage (child_id, day, n) values (cid, current_date, 1)
    on conflict (child_id, day) do update set n = grade_usage.n + 1 returning n into v_n;
  if v_n > 200 then return jsonb_build_object('error', 'rate_limited'); end if;
  delete from grade_usage where day < current_date - 7;
  return jsonb_build_object('ok', true);
end $$;

-- Fakten für Newtons Begrüßung auf der Anmeldeseite: wer in der Klasse vorne liegt.
-- Ohne PIN abrufbar, deshalb nur Bestwerte mit Namen, kein vollständiger Lernstand.
-- Namen in families.facts_exclude (klein geschrieben) zählen nicht mit, z. B. Test-Zugänge:
--   update public.families set facts_exclude = '{andrea,daniel}' where code = '2B';
alter table public.families add column if not exists facts_exclude text[] not null default '{}';

create or replace function public.class_facts(p_code text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare fid uuid := _family(p_code); res jsonb;
begin
  if fid is null then return jsonb_build_object('error', 'unknown_family'); end if;
  with kids as (
    select c.id, c.name, c.state from children c join families f on f.id = c.family_id
    where c.family_id = fid and not (lower(c.name) = any (f.facts_exclude))
  ), prog as (
    select k.id, p.value as v from kids k,
      lateral jsonb_each(case when jsonb_typeof(k.state->'progress') = 'object' then k.state->'progress' else '{}'::jsonb end) p
    union all
    select k.id, p.value from kids k,
      lateral jsonb_each(case when jsonb_typeof(k.state->'tests') = 'object' then k.state->'tests' else '{}'::jsonb end) t,
      lateral jsonb_each(case when jsonb_typeof(t.value->'progress') = 'object' then t.value->'progress' else '{}'::jsonb end) p
  ), per as (
    select k.id, k.name, coalesce(sum((g.v->>'attempts')::int), 0) as answers, coalesce(sum((g.v->>'correctCount')::int), 0) as right_n,
      count(g.v) as questions, count(*) filter (where (g.v->>'streak')::int > 0) as mastered
    from kids k left join prog g on g.id = k.id group by k.id, k.name
  ), tst as (
    select k.id, count(a.id) as tests, coalesce(sum(a.counted), 0) as points,
      coalesce(round(max(a.counted / nullif(a.max_points, 0)) * 100), 0) as best,
      count(a.id) filter (where a.taken_at > now() - interval '7 days') as week
    from kids k left join attempts a on a.child_id = k.id group by k.id
  ), m as (
    select 'answers' as k, name, answers::numeric as n from per
    union all select 'right', name, right_n from per
    union all select 'questions', name, questions from per
    union all select 'mastered', name, mastered from per
    union all select 'tests', p.name, t.tests from per p join tst t using (id)
    union all select 'points', p.name, t.points from per p join tst t using (id)
    union all select 'best', p.name, t.best from per p join tst t using (id)
    union all select 'week', p.name, t.week from per p join tst t using (id)
  ), top as (select k, max(n) as mx from m group by k having max(n) > 0)
  select jsonb_build_object(
    'kids', (select count(*) from per),
    'answers', (select coalesce(sum(answers), 0) from per),
    'ranking', coalesce((select jsonb_agg(jsonb_build_object('name', r.name, 'n', r.right_n) order by r.right_n desc, r.name)
      from (select name, right_n from per where right_n > 0 order by right_n desc, name limit 3) r), '[]'::jsonb),
    'facts', coalesce((select jsonb_agg(jsonb_build_object('k', top.k, 'n', top.mx,
      'names', (select jsonb_agg(m.name order by m.name) from m where m.k = top.k and m.n = top.mx)) order by top.k) from top), '[]'::jsonb))
  into res;
  return res;
exception when others then
  return jsonb_build_object('kids', 0, 'answers', 0, 'ranking', '[]'::jsonb, 'facts', '[]'::jsonb);
end $$;

-- Rechte: Alles sperren, dann nur die Funktionen freigeben, die die Web-App braucht.
-- Klassen anlegen, Namenslisten lesen und Klassen löschen geht von außen nicht.
revoke all on all functions in schema public from public;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    revoke all on function public._clean_code(text), public._family(text), public._child(text, uuid), public._check_pin(text, text),
      public.create_family(text), public.family_children(text), public.add_child(text, text), public.delete_family(text, text) from anon, authenticated;
    grant execute on function public.login(text, text), public.grade_ticket(text, uuid), public.class_facts(text),
      public.load_state(text, uuid), public.save_state(text, uuid, jsonb), public.add_attempt(text, uuid, jsonb),
      public.parent_overview(text, text), public.remove_child(text, text, uuid) to anon, authenticated;
  end if;
end $$;
