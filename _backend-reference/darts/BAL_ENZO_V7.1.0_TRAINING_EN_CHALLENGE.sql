-- Bal Enzo Darts V7.1.0
-- Nieuwe on-the-spot challengewedstrijden + individuele trainingsoefeningen.
-- Uitvoeren in Supabase SQL Editor nadat de V7.1.0 frontend is geïnstalleerd.

begin;

create table if not exists public.dart_training_sessions (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references public.club_players(id),
  device_id uuid not null references public.dartboard_devices(id),
  exercise_type text not null check (exercise_type in ('scoring','doubles','checkouts','bullseye')),
  status text not null default 'active' check (status in ('active','completed','cancelled')),
  started_at timestamptz not null default now(),
  completed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.dart_training_attempts (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.dart_training_sessions(id) on delete cascade,
  target text not null,
  darts_attempted integer not null check (darts_attempted between 1 and 3),
  hits integer not null check (hits between 0 and 3),
  darts_used integer check (darts_used between 1 and 3),
  success boolean,
  created_at timestamptz not null default now()
);

create index if not exists dart_training_sessions_player_idx
  on public.dart_training_sessions(player_id, exercise_type, started_at desc);
create index if not exists dart_training_attempts_session_idx
  on public.dart_training_attempts(session_id, created_at);

alter table public.dart_training_sessions enable row level security;
alter table public.dart_training_attempts enable row level security;
revoke all on public.dart_training_sessions from anon, authenticated;
revoke all on public.dart_training_attempts from anon, authenticated;

-- Directe challenge aan het scorebord: beide spelers zijn aanwezig en bevestigen
-- de start en uitslag met hun bestaande persoonlijke PIN.
create or replace function public.create_board_challenge_match(
  p_device_token text,
  p_player1_id uuid,
  p_player2_id uuid,
  p_starting_score integer default 501,
  p_best_of integer default 5,
  p_double_out boolean default true,
  p_starting_side integer default 1
) returns jsonb
language plpgsql security definer set search_path = ''
as $function$
declare
  v_device_id uuid;
  v_board_id uuid;
  v_settings jsonb;
  v_p1 public.club_players%rowtype;
  v_p2 public.club_players%rowtype;
  v_challenge_id uuid;
  v_match_id uuid;
begin
  perform pg_advisory_xact_lock(827364293::bigint);
  v_device_id := public.verify_board_device(p_device_token);
  select board_id into v_board_id from public.dartboard_devices
   where id=v_device_id and active=true and revoked_at is null;
  if v_board_id is null then raise exception 'Tablet niet beschikbaar.'; end if;
  select settings into v_settings from public.competition_settings
   where competition='challenge' and enabled=true;
  if not found then raise exception 'Challenge Matches zijn uitgeschakeld.'; end if;
  if exists(select 1 from public.darts_matches where board_id=v_board_id and status in
    ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation'))
    then raise exception 'Dit dartbord is reeds bezet.'; end if;
  if exists(select 1 from public.dart_training_sessions where device_id=v_device_id and status='active')
    then raise exception 'Er is al een training actief op dit dartbord.'; end if;
  if p_player1_id is null or p_player2_id is null or p_player1_id=p_player2_id
    then raise exception 'Kies twee verschillende clubspelers.'; end if;
  if p_starting_score is null or p_starting_score not in (301,501,701) then raise exception 'Ongeldige startscore.'; end if;
  if v_settings ? 'starting_scores' and not ((v_settings->'starting_scores') @> jsonb_build_array(p_starting_score))
    then raise exception 'Deze startscore is niet toegestaan.'; end if;
  if p_best_of is null or p_best_of not between 1 and 31 or p_best_of % 2=0
    then raise exception 'Ongeldig wedstrijdformaat.'; end if;
  if p_double_out is null or (coalesce((v_settings->>'double_out')::boolean,true) and not p_double_out)
    then raise exception 'Double Out is verplicht.'; end if;
  if p_starting_side is null or p_starting_side not in (1,2) then raise exception 'Ongeldige beginnende speler.'; end if;
  select * into v_p1 from public.club_players where id=p_player1_id and active=true and profile_id is not null;
  if not found then raise exception 'Speler 1 is niet beschikbaar of heeft geen accountkoppeling.'; end if;
  select * into v_p2 from public.club_players where id=p_player2_id and active=true and profile_id is not null;
  if not found then raise exception 'Speler 2 is niet beschikbaar of heeft geen accountkoppeling.'; end if;
  if exists(select 1 from public.darts_matches m where m.status in
    ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation')
    and (m.player1_id in (p_player1_id,p_player2_id) or m.player2_id in (p_player1_id,p_player2_id)))
    then raise exception 'Een van deze spelers speelt reeds een andere wedstrijd.'; end if;
  if exists(select 1 from public.club_players cp where cp.id in (p_player1_id,p_player2_id)
    and not exists(select 1 from public.player_pins pp where pp.player_id=cp.id))
    then raise exception 'Beide spelers moeten een persoonlijke PIN hebben.'; end if;

  insert into public.challenges(challenger_id,opponent_id,starting_score,best_of,double_out,
    message,proposed_at,scheduled_at,status,responded_at)
  values(p_player1_id,p_player2_id,p_starting_score,p_best_of,p_double_out,
    'Ter plekke aangemaakt op dartbord',now(),now(),'accepted',now())
  returning id into v_challenge_id;

  insert into public.darts_matches(competition,challenge_id,player1_id,player2_id,
    player1_name,player2_name,starting_score,best_of,double_out,starting_side,
    board_id,device_id,status,requires_confirmation,count_statistics,last_activity_at,revision)
  values('challenge',v_challenge_id,p_player1_id,p_player2_id,v_p1.display_name,v_p2.display_name,
    p_starting_score,p_best_of,p_double_out,p_starting_side,v_board_id,v_device_id,
    'awaiting_start_confirmation',true,true,now(),1)
  returning id into v_match_id;

  return jsonb_build_object('success',true,'match_id',v_match_id,'challenge_id',v_challenge_id,
    'status','awaiting_start_confirmation','requires_confirmation',true,'count_statistics',true,'revision',1);
end;
$function$;
revoke all on function public.create_board_challenge_match(text,uuid,uuid,integer,integer,boolean,integer) from public;
grant execute on function public.create_board_challenge_match(text,uuid,uuid,integer,integer,boolean,integer) to anon, authenticated;

create or replace function public.start_dart_training(
  p_device_token text,
  p_player_id uuid,
  p_pin text,
  p_exercise_type text
) returns jsonb
language plpgsql security definer set search_path = ''
as $function$
declare
  v_device_id uuid;
  v_verification jsonb;
  v_session_id uuid;
  v_player_name text;
  v_existing public.dart_training_sessions%rowtype;
  v_rounds integer;
  v_hits integer;
begin
  perform pg_advisory_xact_lock(827364293::bigint);
  v_device_id := public.verify_board_device(p_device_token);
  if p_exercise_type not in ('scoring','doubles','checkouts','bullseye') then
    raise exception 'Onbekende trainingsoefening.';
  end if;
  select display_name into v_player_name from public.club_players
    where id=p_player_id and active=true;
  if v_player_name is null then raise exception 'Speler niet beschikbaar.'; end if;
  if exists(select 1 from public.darts_matches where board_id=(select board_id from public.dartboard_devices where id=v_device_id)
    and status in ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation')) then
    raise exception 'Dit dartbord is momenteel bezet door een wedstrijd.';
  end if;
  if exists(select 1 from public.darts_matches where status in
    ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation')
    and p_player_id in (player1_id,player2_id)) then
    raise exception 'Deze speler speelt momenteel een wedstrijd.';
  end if;
  select * into v_existing from public.dart_training_sessions
    where device_id=v_device_id and status='active' for update;
  if found and (v_existing.player_id<>p_player_id or v_existing.exercise_type<>p_exercise_type) then
    raise exception 'Er staat nog een andere training open op dit dartbord. Rond die eerst af.';
  end if;
  v_verification := public.verify_board_player_pin(v_device_id,p_player_id,p_pin);
  if not coalesce((v_verification->>'success')::boolean,false) then
    return v_verification;
  end if;
  if v_existing.id is not null then
    select count(*),coalesce(sum(hits),0) into v_rounds,v_hits
      from public.dart_training_attempts where session_id=v_existing.id;
    return jsonb_build_object('success',true,'session_id',v_existing.id,
      'player_id',p_player_id,'player_name',v_player_name,'exercise_type',p_exercise_type,
      'rounds',v_rounds,'hits',v_hits,'resumed',true);
  end if;
  insert into public.dart_training_sessions(player_id,device_id,exercise_type)
    values(p_player_id,v_device_id,p_exercise_type) returning id into v_session_id;
  return jsonb_build_object('success',true,'session_id',v_session_id,
    'player_id',p_player_id,'player_name',v_player_name,'exercise_type',p_exercise_type,
    'rounds',0,'hits',0,'resumed',false);
end;
$function$;
revoke all on function public.start_dart_training(text,uuid,text,text) from public;
grant execute on function public.start_dart_training(text,uuid,text,text) to anon, authenticated;

create or replace function public.record_dart_training_attempt(
  p_device_token text,
  p_session_id uuid,
  p_target text,
  p_darts_attempted integer default 3,
  p_hits integer default 0,
  p_darts_used integer default null,
  p_success boolean default null
) returns jsonb
language plpgsql security definer set search_path = ''
as $function$
declare
  v_device_id uuid;
  v_session public.dart_training_sessions%rowtype;
  v_attempt_id uuid;
  v_attempts integer;
  v_hits integer;
begin
  v_device_id := public.verify_board_device(p_device_token);
  select * into v_session from public.dart_training_sessions
    where id=p_session_id and device_id=v_device_id and status='active' for update;
  if not found then raise exception 'Trainingsessie niet actief op dit dartbord.'; end if;
  if p_darts_attempted not between 1 and 3 or p_hits not between 0 and p_darts_attempted then
    raise exception 'Ongeldig aantal darts of treffers.';
  end if;
  if v_session.exercise_type='scoring' and p_target not in ('20','19','18') then raise exception 'Kies 20, 19 of 18.'; end if;
  if v_session.exercise_type='doubles' and p_target !~ '^D([1-9]|1[0-9]|20)$' then raise exception 'Kies een dubbel van D1 tot D20.'; end if;
  if v_session.exercise_type='bullseye' and p_target not in ('25','50') then raise exception 'Kies 25 of 50.'; end if;
  if v_session.exercise_type='checkouts' then
    if p_target !~ '^(4[1-9]|[5-9][0-9]|1[0-6][0-9]|170)$' or p_darts_attempted<>1 or p_hits not in (0,1) then
      raise exception 'Ongeldige checkoutregistratie.';
    end if;
    if p_hits=1 and p_darts_used not between 1 and 3 then raise exception 'Geef aan hoeveel darts je nodig had.'; end if;
    if p_hits=0 then p_darts_used:=null; end if;
  else
    p_darts_used:=null; p_success:=null;
  end if;
  insert into public.dart_training_attempts(session_id,target,darts_attempted,hits,darts_used,success)
    values(p_session_id,p_target,p_darts_attempted,p_hits,p_darts_used,case when v_session.exercise_type='checkouts' then p_hits=1 else null end)
    returning id into v_attempt_id;
  select count(*),coalesce(sum(hits),0) into v_attempts,v_hits
    from public.dart_training_attempts where session_id=p_session_id;
  return jsonb_build_object('success',true,'attempt_id',v_attempt_id,'rounds',v_attempts,'hits',v_hits);
end;
$function$;
revoke all on function public.record_dart_training_attempt(text,uuid,text,integer,integer,integer,boolean) from public;
grant execute on function public.record_dart_training_attempt(text,uuid,text,integer,integer,integer,boolean) to anon, authenticated;

create or replace function public.finish_dart_training(
  p_device_token text,
  p_session_id uuid,
  p_cancel boolean default false
) returns jsonb
language plpgsql security definer set search_path = ''
as $function$
declare
  v_device_id uuid;
  v_session public.dart_training_sessions%rowtype;
  v_rounds integer;
  v_darts integer;
  v_hits integer;
  v_success integer;
begin
  v_device_id := public.verify_board_device(p_device_token);
  select * into v_session from public.dart_training_sessions
    where id=p_session_id and device_id=v_device_id and status='active' for update;
  if not found then raise exception 'Trainingsessie niet actief.'; end if;
  select count(*),coalesce(sum(darts_attempted),0),coalesce(sum(hits),0),count(*) filter(where success=true)
    into v_rounds,v_darts,v_hits,v_success from public.dart_training_attempts where session_id=p_session_id;
  update public.dart_training_sessions set status=case when p_cancel then 'cancelled' else 'completed' end,
    completed_at=now() where id=p_session_id;
  return jsonb_build_object('success',true,'session_id',p_session_id,'exercise_type',v_session.exercise_type,
    'rounds',v_rounds,'darts_attempted',v_darts,'hits',v_hits,
    'hit_percentage',case when v_darts=0 then 0 else round(100.0*v_hits/v_darts,2) end,
    'successful_checkouts',v_success);
end;
$function$;
revoke all on function public.finish_dart_training(text,uuid,boolean) from public;
grant execute on function public.finish_dart_training(text,uuid,boolean) to anon, authenticated;

create or replace function public.app_get_my_training_statistics()
returns jsonb language plpgsql stable security definer set search_path = ''
as $function$
declare v_player_id uuid; v_result jsonb;
begin
  if auth.uid() is null then raise exception 'Je moet ingelogd zijn.'; end if;
  v_player_id := public.current_club_player();
  if v_player_id is null then return jsonb_build_object('success',true,'exercises','[]'::jsonb); end if;
  select coalesce(jsonb_agg(jsonb_build_object(
    'exercise_type',q.exercise_type,'sessions',q.sessions,'rounds',q.rounds,
    'darts_attempted',q.darts_attempted,'hits',q.hits,
    'hit_percentage',case when q.darts_attempted=0 then 0 else round(100.0*q.hits/q.darts_attempted,2) end,
    'successful_checkouts',q.successful_checkouts,'last_session',q.last_session
  ) order by q.exercise_type),'[]'::jsonb) into v_result
  from (
    select s.exercise_type,count(distinct s.id)::integer sessions,count(a.id)::integer rounds,
      coalesce(sum(a.darts_attempted),0)::integer darts_attempted,
      coalesce(sum(a.hits),0)::integer hits,
      count(*) filter(where a.success=true)::integer successful_checkouts,
      max(s.completed_at) last_session
    from public.dart_training_sessions s left join public.dart_training_attempts a on a.session_id=s.id
    where s.player_id=v_player_id and s.status='completed'
    group by s.exercise_type
  ) q;
  return jsonb_build_object('success',true,'exercises',v_result);
end;
$function$;
revoke all on function public.app_get_my_training_statistics() from public;
grant execute on function public.app_get_my_training_statistics() to authenticated;

-- Doorklik per oefening: doel-/targetverdeling en recente sessies.
create or replace function public.app_get_my_training_exercise_detail(p_exercise_type text)
returns jsonb language plpgsql stable security definer set search_path = ''
as $function$
declare v_player_id uuid; v_targets jsonb; v_sessions jsonb;
begin
  if auth.uid() is null then raise exception 'Je moet ingelogd zijn.'; end if;
  if p_exercise_type not in ('scoring','doubles','checkouts','bullseye') then
    raise exception 'Ongeldige trainingsoefening.';
  end if;
  v_player_id := public.current_club_player();
  if v_player_id is null then raise exception 'Geen gekoppeld spelersprofiel gevonden.'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
    'target',q.target,'rounds',q.rounds,'darts_attempted',q.darts_attempted,
    'hits',q.hits,'hit_percentage',case when q.darts_attempted=0 then 0 else round(100.0*q.hits/q.darts_attempted,2) end,
    'successful_checkouts',q.successful_checkouts
  ) order by q.target),'[]'::jsonb) into v_targets
  from (
    select a.target,count(*)::integer rounds,coalesce(sum(a.darts_attempted),0)::integer darts_attempted,
      coalesce(sum(a.hits),0)::integer hits,count(*) filter(where a.success=true)::integer successful_checkouts
    from public.dart_training_sessions s join public.dart_training_attempts a on a.session_id=s.id
    where s.player_id=v_player_id and s.exercise_type=p_exercise_type and s.status='completed'
    group by a.target
  ) q;
  select coalesce(jsonb_agg(jsonb_build_object(
    'completed_at',q.completed_at,'rounds',q.rounds,'darts_attempted',q.darts_attempted,
    'hits',q.hits,'hit_percentage',case when q.darts_attempted=0 then 0 else round(100.0*q.hits/q.darts_attempted,2) end,
    'successful_checkouts',q.successful_checkouts
  ) order by q.completed_at desc),'[]'::jsonb) into v_sessions
  from (
    select s.id,s.completed_at,count(a.id)::integer rounds,coalesce(sum(a.darts_attempted),0)::integer darts_attempted,
      coalesce(sum(a.hits),0)::integer hits,count(*) filter(where a.success=true)::integer successful_checkouts
    from public.dart_training_sessions s left join public.dart_training_attempts a on a.session_id=s.id
    where s.player_id=v_player_id and s.exercise_type=p_exercise_type and s.status='completed'
    group by s.id,s.completed_at order by s.completed_at desc limit 30
  ) q;
  return jsonb_build_object('success',true,'exercise_type',p_exercise_type,'targets',v_targets,'sessions',v_sessions);
end;
$function$;
revoke all on function public.app_get_my_training_exercise_detail(text) from public;
grant execute on function public.app_get_my_training_exercise_detail(text) to authenticated;

commit;
notify pgrst, 'reload schema';
