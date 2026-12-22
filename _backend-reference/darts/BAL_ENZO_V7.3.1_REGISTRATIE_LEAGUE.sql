-- Bal Enzo Darts V7.3.0
-- Zelfregistratie clubspelers, automatische ladderdeelname en League-opt-out vóór start.
-- Uitvoeren in Supabase SQL Editor nadat de V7.3.0 frontend is geïnstalleerd.

begin;

drop function if exists public.app_register_my_club_player();

create or replace function public.app_register_my_club_player(p_player_id uuid default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_player public.club_players%rowtype;
  v_matches integer;
  v_season public.competition_seasons%rowtype;
  v_division public.league_divisions%rowtype;
  v_seed integer;
  v_league_enrolled boolean := false;
  v_ladder_enrolled boolean := false;
  v_message text;
begin
  if v_uid is null then raise exception 'Je moet ingelogd zijn.'; end if;
  perform pg_advisory_xact_lock(827364293::bigint);

  select * into v_profile from public.profiles where id=v_uid for update;
  if not found then raise exception 'Accountprofiel ontbreekt. Meld je opnieuw aan of neem contact op met de beheerder.'; end if;

  select * into v_player from public.club_players where profile_id=v_uid for update;
  if not found then
    if nullif(trim(v_profile.first_name),'') is null or nullif(trim(v_profile.last_name),'') is null then
      raise exception 'Vul eerst je voornaam en achternaam in bij Mijn profiel.';
    end if;

    if p_player_id is not null then
      select * into v_player from public.club_players cp
       where cp.id=p_player_id and cp.active=true for update;
      if not found then raise exception 'Dit clubprofiel bestaat niet meer of is niet actief.'; end if;
      if v_player.profile_id is not null and v_player.profile_id <> v_uid then
        raise exception 'Dit clubspelersprofiel is al aan een ander account gekoppeld.';
      end if;
      update public.club_players set profile_id=v_uid, updated_at=now()
       where id=v_player.id returning * into v_player;
    else
      select count(*) into v_matches
        from public.club_players cp
       where lower(trim(cp.first_name))=lower(trim(v_profile.first_name))
         and lower(trim(cp.last_name))=lower(trim(v_profile.last_name));
      if v_matches > 1 then
        raise exception 'Er zijn meerdere clubspelers met deze naam. Kies je bestaande profiel uit de suggesties.';
      elsif v_matches = 1 then
        select * into v_player from public.club_players cp
         where lower(trim(cp.first_name))=lower(trim(v_profile.first_name))
           and lower(trim(cp.last_name))=lower(trim(v_profile.last_name))
         for update;
        if v_player.profile_id is not null and v_player.profile_id <> v_uid then
          raise exception 'Dit clubspelersprofiel is al aan een ander account gekoppeld.';
        end if;
        update public.club_players set profile_id=v_uid, updated_at=now() where id=v_player.id returning * into v_player;
      else
        insert into public.club_players(first_name,last_name,display_name,active,profile_id)
        values(trim(v_profile.first_name),trim(v_profile.last_name),
               coalesce(nullif(trim(v_profile.display_name),''),trim(v_profile.first_name)||' '||trim(v_profile.last_name)),true,v_uid)
        returning * into v_player;
      end if;
    end if;
  end if;

  -- Een nieuw clublid sluit automatisch onderaan aan bij de actieve Dartsladder.
  select * into v_season from public.competition_seasons
   where competition='ladder' and status='active'
   order by start_date desc nulls last, created_at desc limit 1 for update;
  if found and v_player.active and not exists(select 1 from public.ladder_entries where season_id=v_season.id and player_id=v_player.id and active) then
    select coalesce(max(position),0)+1 into v_seed from public.ladder_entries where season_id=v_season.id;
    if exists(select 1 from public.ladder_entries where season_id=v_season.id and player_id=v_player.id) then
      update public.ladder_entries set active=true, position=v_seed where season_id=v_season.id and player_id=v_player.id;
    else
      insert into public.ladder_entries(season_id,player_id,position,active)
      values(v_season.id,v_player.id,v_seed,true);
    end if;
    insert into public.ladder_rank_history(season_id,player_id,new_position,reason)
    values(v_season.id,v_player.id,v_seed,'new_player');
    v_ladder_enrolled := true;
  elsif exists(select 1 from public.ladder_entries where season_id=v_season.id and player_id=v_player.id and active) then
    v_ladder_enrolled := true;
  end if;

  -- League: alleen automatisch inschrijven in een nog niet gestarte draft en enkel als er plaats is.
  select * into v_season from public.competition_seasons
   where competition='league' and status='draft'
   order by start_date asc nulls last, created_at desc limit 1 for update;
  if found and v_player.active then
    if exists(select 1 from public.league_entries where season_id=v_season.id and player_id=v_player.id and active) then
      v_league_enrolled := true;
    else
      select d.* into v_division
        from public.league_divisions d
       where d.season_id=v_season.id
         and (select count(*) from public.league_entries e where e.division_id=d.id and e.active) < d.max_players
       order by d.division_number
       limit 1 for update;
      if found then
        select coalesce(max(seed_position),0)+1 into v_seed
          from public.league_entries where division_id=v_division.id;
        if exists(select 1 from public.league_entries where season_id=v_season.id and player_id=v_player.id) then
          update public.league_entries set active=true, division_id=v_division.id, seed_position=v_seed
           where season_id=v_season.id and player_id=v_player.id;
        else
          insert into public.league_entries(season_id,division_id,player_id,active,seed_position)
          values(v_season.id,v_division.id,v_player.id,true,v_seed);
        end if;
        v_league_enrolled := true;
      end if;
    end if;
  end if;

  v_message := case when v_league_enrolled then 'Je bent gekoppeld aan je clubprofiel en ingeschreven voor de League.'
                    when v_ladder_enrolled then 'Je bent gekoppeld aan je clubprofiel en staat op de Dartsladder. De League is momenteel vol of al gestart.'
                    else 'Je clubprofiel is aangemaakt en gekoppeld.' end;
  return jsonb_build_object('success',true,'player_id',v_player.id,'player_name',v_player.display_name,
    'league_enrolled',v_league_enrolled,'ladder_enrolled',v_ladder_enrolled,'message',v_message);
end;
$function$;

create or replace function public.app_withdraw_from_draft_league()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_player_id uuid;
  v_season_id uuid;
begin
  if auth.uid() is null then raise exception 'Je moet ingelogd zijn.'; end if;
  perform pg_advisory_xact_lock(827364293::bigint);
  select id into v_player_id from public.club_players where profile_id=auth.uid() and active;
  if v_player_id is null then raise exception 'Je account is niet gekoppeld aan een actieve clubspeler.'; end if;
  select id into v_season_id from public.competition_seasons
   where competition='league' and status='draft'
   order by start_date asc nulls last, created_at desc limit 1 for update;
  if v_season_id is null then raise exception 'De League is al gestart of er is geen voorbereide League.'; end if;
  update public.league_entries set active=false
   where season_id=v_season_id and player_id=v_player_id and active=true;
  if not found then raise exception 'Je bent niet ingeschreven voor deze League.'; end if;
  return jsonb_build_object('success',true,'withdrawn',true,'message','Je bent uitgeschreven voor de League.');
end;
$function$;


create or replace function public.admin_import_league_seed_players()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_name text;
  v_first text;
  v_last text;
  v_added integer := 0;
  v_existing integer := 0;
  v_names text[] := array[
    'Ronny De Backer','Lander Diels','Jaimie Vranckx','Yannick DS',
    'Johan De Cleyn','Tio Van Ginneken','Steve Vanroosbroek','Angelo Plettinckx',
    'Johan van der Kinderen','Jason Vanrijkel','Peter Helsen','David Klinckaert',
    'Mathias Robeyns','Anthony Patrick','Ken Weber','Thijs Staubach',
    'Marco Meersman','Thierry Vanhoucke','Iwan Verbraeken','Enzo Kats',
    'Kurt Alpaerts','Sten Verbraeken','Erik Deckers','Stefan Peeters',
    'Nico Weuts','Christian Swolfs','Bart Loyson','Michel Borgers',
    'Andreas Telser','Marc Vermeiren','Nasja Segal'
  ];
begin
  if not public.is_darts_admin() then raise exception 'Geen beheerdersrechten.'; end if;
  perform pg_advisory_xact_lock(827364293::bigint);
  foreach v_name in array v_names loop
    if exists(select 1 from public.club_players where lower(trim(display_name))=lower(trim(v_name))) then
      v_existing := v_existing + 1;
      continue;
    end if;
    v_first := split_part(trim(v_name),' ',1);
    v_last := trim(substring(trim(v_name) from length(v_first)+1));
    insert into public.club_players(first_name,last_name,display_name,active)
    values(v_first,v_last,trim(v_name),true);
    v_added := v_added + 1;
  end loop;
  insert into public.darts_admin_audit(admin_id,action,details)
  values(auth.uid(),'league_seed_players_imported',jsonb_build_object('added',v_added,'already_existing',v_existing,'total',cardinality(v_names)));
  return jsonb_build_object('success',true,'added',v_added,'already_existing',v_existing,'total',cardinality(v_names));
end;
$function$;

grant execute on function public.admin_import_league_seed_players() to authenticated;

grant execute on function public.app_register_my_club_player(uuid) to authenticated;
grant execute on function public.app_withdraw_from_draft_league() to authenticated;

commit;
