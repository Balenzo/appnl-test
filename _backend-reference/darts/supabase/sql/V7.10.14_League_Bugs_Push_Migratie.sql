-- Bal Enzo Darts V7.10.14
-- Inclusief de databasecorrecties voor League, clubprofielen en pushmeldingen uit de V7.10.13-reeks.
-- Correcties voor verwijderbare clubprofielen, onbeperkte League-inschrijving,
-- het behoud van de bestaande Sportconnexions-startlijst en League-pushmeldingen.
-- Vereist: V7.10.11 FIX1 en V7.10.12 migraties zijn succesvol uitgevoerd.
BEGIN;

-- 1) De bestaande accountgekoppelde spelers uit de Sportconnexions-startlijst
-- blijven ingeschreven in het huidige open draftseizoen.
-- Alleen de expliciet gebruikte startlijstnamen worden overgenomen; andere
-- gekoppelde app-accounts worden niet automatisch ingeschreven.
INSERT INTO public.self_signup_league(season_id, player_id)
SELECT s.id, lp.id
FROM (
  SELECT id
  FROM public.competition_seasons
  WHERE competition='league' AND status='draft'
  ORDER BY start_date ASC NULLS LAST, created_at DESC
  LIMIT 1
) s
JOIN public.self_signup_seasons ss ON ss.season_id=s.id
JOIN public.league_players lp ON lp.active=true AND lp.profile_id IS NOT NULL
JOIN (VALUES
  ('Ronny De Backer'),('Lander Diels'),('Jaimie Vranckx'),('Yannick DS'),
  ('Johan De Cleyn'),('Tio Van Ginneken'),('Steve Vanroosbroek'),('Angelo Plettinckx'),
  ('Johan van der Kinderen'),('Jason Vanrijkel'),('Peter Helsen'),('David Klinckaert'),
  ('Mathias Robeyns'),('Anthony Patrick'),('Ken Weber'),('Thijs Staubach'),
  ('Marco Meersman'),('Thierry Vanhoucke'),('Iwan Verbraeken'),('Enzo Kats'),
  ('Kurt Alpaerts'),('Sten Verbraeken'),('Erik Deckers'),('Stefan Peeters'),
  ('Nico Weuts'),('Christian Swolfs'),('Bart Loyson'),('Michel Borgers'),
  ('Andreas Telser'),('Marc Vermeiren'),('Nasja Segal')
) AS seed(display_name)
  ON lower(trim(lp.display_name))=lower(trim(seed.display_name))
ON CONFLICT (season_id, player_id) DO NOTHING;

-- 2) Verwijder het maximum van 32 voor de zelfinschrijving.
-- Het aantal League-reeksen groeit mee; iedere reeks bevat 2 tot 8 deelnemers.
CREATE OR REPLACE FUNCTION public.app_set_my_season_signup(p_season_id uuid, p_join boolean)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
DECLARE
  s public.competition_seasons%ROWTYPE;
  v_player uuid;
  v_cancelled integer := 0;
  v_rank integer;
BEGIN
  IF auth.uid() IS NULL OR p_join IS NULL THEN RAISE EXCEPTION 'Ongeldige aanvraag.'; END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  SELECT * INTO s FROM public.competition_seasons
  WHERE id=p_season_id AND status IN ('draft','active') AND competition IN ('ladder','league') FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Dit seizoen is gesloten.'; END IF;
  IF p_join AND ((s.end_date IS NOT NULL AND s.end_date < (now() AT TIME ZONE 'Europe/Brussels')::date)
    OR NOT EXISTS (SELECT 1 FROM public.competition_settings WHERE competition=s.competition AND enabled)) THEN
    RAISE EXCEPTION 'De inschrijvingen zijn gesloten.';
  END IF;

  IF s.competition='ladder' THEN
    SELECT id INTO v_player FROM public.club_players WHERE profile_id=auth.uid() AND active;
    IF v_player IS NULL AND p_join THEN
      INSERT INTO public.club_players(first_name,last_name,display_name,active,profile_id)
      SELECT coalesce(nullif(p.first_name,''),'Speler'),coalesce(p.last_name,''),
             coalesce(nullif(p.display_name,''),concat_ws(' ',p.first_name,p.last_name)),true,p.id
      FROM public.profiles p WHERE p.id=auth.uid() RETURNING id INTO v_player;
    END IF;
    IF v_player IS NULL THEN RAISE EXCEPTION 'Er is geen actief clubspelersprofiel gekoppeld aan je account.'; END IF;
    IF NOT p_join THEN
      IF EXISTS (SELECT 1 FROM public.darts_matches WHERE season_id=s.id AND v_player IN (player1_id,player2_id)
        AND status IN ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation','disputed')) THEN
        RAISE EXCEPTION 'Rond eerst je lopende of betwiste wedstrijd af.';
      END IF;
      UPDATE public.darts_matches SET status='cancelled',revision=revision+1,updated_at=now()
      WHERE season_id=s.id AND v_player IN (player1_id,player2_id) AND status IN ('scheduled','postponed');
      GET DIAGNOSTICS v_cancelled=ROW_COUNT;
      UPDATE public.ladder_entries SET active=false WHERE season_id=s.id AND player_id=v_player;
    ELSE
      SELECT position INTO v_rank FROM public.ladder_entries WHERE season_id=s.id AND player_id=v_player;
      IF FOUND THEN UPDATE public.ladder_entries SET active=true WHERE season_id=s.id AND player_id=v_player;
      ELSE
        SELECT coalesce(max(position),0)+1 INTO v_rank FROM public.ladder_entries WHERE season_id=s.id;
        INSERT INTO public.ladder_entries(season_id,player_id,position) VALUES(s.id,v_player,v_rank);
        INSERT INTO public.ladder_rank_history(season_id,player_id,new_position,reason)
        VALUES(s.id,v_player,v_rank,CASE WHEN s.status='draft' THEN 'initial' ELSE 'new_player' END);
      END IF;
    END IF;
  ELSE
    IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id=auth.uid()) THEN RAISE EXCEPTION 'Je app-account is niet volledig beschikbaar.'; END IF;
    v_player := public.v711_ensure_league_player(auth.uid());
    IF p_join THEN
      IF s.status<>'draft' OR NOT EXISTS (SELECT 1 FROM public.self_signup_seasons WHERE season_id=s.id)
         OR EXISTS (SELECT 1 FROM public.league_divisions WHERE season_id=s.id)
         OR EXISTS (SELECT 1 FROM public.league_rounds WHERE season_id=s.id) THEN
        RAISE EXCEPTION 'De inschrijvingen voor dit League-seizoen zijn gesloten.';
      END IF;
      INSERT INTO public.self_signup_league(season_id,player_id) VALUES(s.id,v_player) ON CONFLICT DO NOTHING;
    ELSE
      IF s.status<>'draft' THEN RAISE EXCEPTION 'Uitschrijven kan niet meer zodra de League gestart is.'; END IF;
      IF EXISTS (SELECT 1 FROM public.league_rounds WHERE season_id=s.id)
         OR EXISTS (SELECT 1 FROM public.darts_matches WHERE season_id=s.id AND v_player IN (player1_id,player2_id)
           AND status IN ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation','disputed')) THEN
        RAISE EXCEPTION 'Deze League heeft al een speelschema. Neem contact op met de beheerder.';
      END IF;
      DELETE FROM public.self_signup_league WHERE season_id=s.id AND player_id=v_player;
      UPDATE public.league_entries SET active=false WHERE season_id=s.id AND player_id=v_player;
    END IF;
  END IF;
  RETURN jsonb_build_object('success',true,'cancelled_matches',v_cancelled);
END;
$function$;
REVOKE ALL ON FUNCTION public.app_set_my_season_signup(uuid,boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_set_my_season_signup(uuid,boolean) TO authenticated;

-- 3) Toon de volledige inschrijvingslijst, inclusief wachtlijst, zowel tijdens
-- de draft als wanneer de gekozen groep al gestart is.
CREATE OR REPLACE FUNCTION public.app_get_league_signup_overview()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_me uuid; v_has_profile boolean:=false; v_has_pin boolean:=false; v_result jsonb;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    SELECT EXISTS(SELECT 1 FROM public.profiles WHERE id=auth.uid()) INTO v_has_profile;
    SELECT id INTO v_me FROM public.league_players WHERE profile_id=auth.uid() AND active=true LIMIT 1;
    IF v_me IS NOT NULL THEN SELECT EXISTS(SELECT 1 FROM public.player_pins WHERE player_id=v_me) INTO v_has_pin; END IF;
  END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'id',s.id,'name',s.name,'status',s.status,'start_date',s.start_date,
    'linked',v_has_profile,
    'enrolled',CASE WHEN s.status='draft' THEN
      (EXISTS(SELECT 1 FROM public.self_signup_league q WHERE q.season_id=s.id AND q.player_id=v_me)
       OR EXISTS(SELECT 1 FROM public.league_entries e WHERE e.season_id=s.id AND e.player_id=v_me AND e.active))
      ELSE EXISTS(SELECT 1 FROM public.league_entries e WHERE e.season_id=s.id AND e.player_id=v_me AND e.active) END,
    'can_join',auth.uid() IS NOT NULL AND v_has_profile AND s.status='draft'
      AND EXISTS(SELECT 1 FROM public.self_signup_seasons a WHERE a.season_id=s.id)
      AND NOT EXISTS(SELECT 1 FROM public.self_signup_league q WHERE q.season_id=s.id AND q.player_id=v_me)
      AND NOT EXISTS(SELECT 1 FROM public.league_entries e WHERE e.season_id=s.id AND e.player_id=v_me AND e.active)
      AND NOT EXISTS(SELECT 1 FROM public.league_divisions d WHERE d.season_id=s.id)
      AND NOT EXISTS(SELECT 1 FROM public.league_rounds r WHERE r.season_id=s.id)
      AND EXISTS(SELECT 1 FROM public.competition_settings c WHERE c.competition='league' AND c.enabled)
      AND (s.end_date IS NULL OR s.end_date >= (now() AT TIME ZONE 'Europe/Brussels')::date),
    'players',coalesce((SELECT jsonb_agg(jsonb_build_object('player_name',x.display_name) ORDER BY x.display_name)
      FROM (
        SELECT DISTINCT lp.id,lp.display_name
        FROM public.self_signup_league q JOIN public.league_players lp ON lp.id=q.player_id AND lp.active=true
        WHERE q.season_id=s.id
        UNION
        SELECT DISTINCT lp.id,lp.display_name
        FROM public.league_entries e JOIN public.league_players lp ON lp.id=e.player_id AND lp.active=true
        WHERE e.season_id=s.id AND e.active=true
      ) x),'[]'::jsonb)
  ) ORDER BY s.start_date,s.name),'[]'::jsonb) INTO v_result
  FROM public.competition_seasons s
  WHERE s.competition='league' AND s.status IN ('draft','active')
    AND ((s.status='draft' AND EXISTS(SELECT 1 FROM public.self_signup_seasons a WHERE a.season_id=s.id)) OR s.status='active');
  RETURN jsonb_build_object('seasons',v_result,'has_participant',v_me IS NOT NULL,'has_pin',v_has_pin);
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_league_signup_overview() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.app_get_league_signup_overview() TO anon,authenticated;

-- 4) De voorlopige startlijst in een variabel aantal reeksen verdelen.
-- De beheerpagina berekent evenwichtige reeksgroottes (2 t/m 8 spelers).
CREATE OR REPLACE FUNCTION public.admin_sync_league_divisions(
  p_season_id uuid,
  p_player_ids uuid[],
  p_division_sizes integer[]
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_season public.competition_seasons%ROWTYPE;
  v_division_count integer;
  v_total integer;
  v_found integer;
  v_division_index integer;
  v_player_index integer := 1;
  v_seed integer;
  v_division_id uuid;
  v_player_id uuid;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  SELECT * INTO v_season
  FROM public.competition_seasons
  WHERE id=p_season_id AND competition='league' AND status='draft'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Alleen een League-draft kan worden ingedeeld.'; END IF;
  IF EXISTS(SELECT 1 FROM public.league_rounds WHERE season_id=p_season_id)
     OR EXISTS(SELECT 1 FROM public.darts_matches WHERE season_id=p_season_id AND competition='league') THEN
    RAISE EXCEPTION 'De wedstrijdkalender bestaat al. De indeling kan niet meer worden gewijzigd.';
  END IF;
  IF p_player_ids IS NULL OR p_division_sizes IS NULL THEN
    RAISE EXCEPTION 'Selecteer de ingeschreven spelers en reeksen.';
  END IF;
  v_total := cardinality(p_player_ids);
  v_division_count := cardinality(p_division_sizes);
  IF v_total < 2 OR v_division_count < 1 THEN
    RAISE EXCEPTION 'Er zijn minstens twee spelers nodig om reeksen aan te maken.';
  END IF;
  IF array_position(p_player_ids,NULL::uuid) IS NOT NULL
     OR (SELECT count(DISTINCT player_id) FROM unnest(p_player_ids) AS u(player_id)) <> v_total THEN
    RAISE EXCEPTION 'De spelerslijst bevat een lege of dubbele speler.';
  END IF;
  IF EXISTS(SELECT 1 FROM unnest(p_division_sizes) AS u(size) WHERE size IS NULL OR size<2 OR size>8)
     OR (SELECT coalesce(sum(size),0) FROM unnest(p_division_sizes) AS u(size)) <> v_total THEN
    RAISE EXCEPTION 'Elke reeks moet 2 tot 8 spelers bevatten en de reeksgroottes moeten overeenkomen met de spelerslijst.';
  END IF;
  SELECT count(*) INTO v_found
  FROM public.league_players lp
  WHERE lp.id=ANY(p_player_ids) AND lp.active=true;
  IF v_found <> v_total THEN
    RAISE EXCEPTION 'Eén of meer geselecteerde League-deelnemers zijn niet actief of bestaan niet meer.';
  END IF;
  IF EXISTS(
    SELECT 1 FROM public.self_signup_league q
    JOIN public.league_players lp ON lp.id=q.player_id AND lp.active=true
    WHERE q.season_id=p_season_id AND NOT (q.player_id=ANY(p_player_ids))
  ) THEN
    RAISE EXCEPTION 'Niet alle spelers die zichzelf hebben ingeschreven staan in de voorlopige startlijst. Vernieuw het overzicht en probeer opnieuw.';
  END IF;

  -- Eerst de deelnemers plaatsen. Bestaande puntenaanpassingen blijven behouden.
  FOR v_division_index IN 1..v_division_count LOOP
    INSERT INTO public.league_divisions(season_id,division_number,name,max_players)
    VALUES(p_season_id,v_division_index,'Reeks '||v_division_index,8)
    ON CONFLICT(season_id,division_number)
    DO UPDATE SET name=EXCLUDED.name,max_players=EXCLUDED.max_players
    RETURNING id INTO v_division_id;

    FOR v_seed IN 1..p_division_sizes[v_division_index] LOOP
      v_player_id := p_player_ids[v_player_index];
      INSERT INTO public.league_entries(season_id,player_id,division_id,active,seed_position)
      VALUES(p_season_id,v_player_id,v_division_id,true,v_seed)
      ON CONFLICT(season_id,player_id)
      DO UPDATE SET division_id=EXCLUDED.division_id,active=true,seed_position=EXCLUDED.seed_position;
      v_player_index := v_player_index+1;
    END LOOP;
  END LOOP;

  -- De voorlopige lijst is leidend zolang de draft geen speelschema heeft.
  -- Oude niet-geselecteerde conceptregels worden verwijderd, niet de accounts.
  DELETE FROM public.league_entries
  WHERE season_id=p_season_id AND NOT (player_id=ANY(p_player_ids));
  DELETE FROM public.league_divisions
  WHERE season_id=p_season_id AND division_number>v_division_count;

  INSERT INTO public.darts_admin_audit(admin_id,action,details)
  VALUES(auth.uid(),'league_divisions_synced',jsonb_build_object(
    'season_id',p_season_id,'players',v_total,'division_sizes',p_division_sizes
  ));
  RETURN jsonb_build_object('success',true,'players',v_total,'divisions',v_division_count,'division_sizes',p_division_sizes);
END;
$function$;
REVOKE ALL ON FUNCTION public.admin_sync_league_divisions(uuid,uuid[],integer[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_sync_league_divisions(uuid,uuid[],integer[]) TO authenticated;

-- 5) De bestaande delete-RPC beschikbaar maken in het beheerpaneel.
-- De functie houdt de league_players-identiteit en bestaande League-PIN intact.
REVOKE ALL ON FUNCTION public.admin_delete_club_player(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_delete_club_player(uuid) TO authenticated;

-- 5) Bestaande push-RPC laten zoeken op zowel clubspeler-ID, League-ID als
-- rechtstreeks app-account-ID. Nodig na het ontkoppelen van clubspelersprofielen.
CREATE OR REPLACE FUNCTION public.v7_queue_push(p_players uuid[], p_title text, p_body text, p_route text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF p_players IS NULL OR cardinality(p_players)=0 THEN RETURN; END IF;
  IF to_regclass('public.darts_push_subscriptions') IS NULL OR to_regclass('public.darts_push_outbox') IS NULL THEN
    RETURN;
  END IF;
  EXECUTE $sql$
    INSERT INTO public.darts_push_outbox(endpoint,title,body,route)
    SELECT DISTINCT subscription.endpoint,$2,$3,$4
    FROM public.darts_push_subscriptions subscription
    WHERE subscription.profile_id IN (
      SELECT cp.profile_id FROM public.club_players cp
      WHERE cp.id=ANY($1) AND cp.active=true AND cp.profile_id IS NOT NULL
      UNION
      SELECT lp.profile_id FROM public.league_players lp
      WHERE lp.id=ANY($1) AND lp.active=true AND lp.profile_id IS NOT NULL
      UNION
      SELECT p.id FROM public.profiles p WHERE p.id=ANY($1)
    )
  $sql$ USING p_players,p_title,p_body,p_route;
END;
$function$;
REVOKE ALL ON FUNCTION public.v7_queue_push(uuid[],text,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.v7_queue_push(uuid[],text,text,text) TO service_role;


-- 6) Verwijderen van een clubprofiel moet ook werken als er oude wedstrijden
-- zonder FK-verwijzing bestaan. Stop eerst uitsluitend de niet-League-activiteiten;
-- de afzonderlijke League-identiteit en bijhorende PIN blijven bestaan.
CREATE OR REPLACE FUNCTION public.admin_delete_club_player(p_player_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path = ''
AS $function$
DECLARE
  replacement constant text := 'Verwijderde speler';
  cancelled_ids uuid[];
  v_keep_league boolean := false;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  PERFORM 1 FROM public.club_players WHERE id=p_player_id AND deleted_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Speler niet gevonden of al verwijderd.'; END IF;

  SELECT EXISTS(SELECT 1 FROM public.league_players lp WHERE lp.id=p_player_id)
  INTO v_keep_league;

  IF NOT v_keep_league THEN
    DELETE FROM public.self_signup_league WHERE player_id=p_player_id;
    DELETE FROM public.player_pins WHERE player_id=p_player_id;
    UPDATE public.league_entries SET active=false WHERE player_id=p_player_id;
  END IF;

  -- Deze speler speelt niet langer mee in de clubgebonden onderdelen.
  UPDATE public.ladder_entries SET active=false WHERE player_id=p_player_id;
  WITH cancelled AS (
    UPDATE public.darts_matches SET
      status='cancelled',board_id=NULL,device_id=NULL,revision=revision+1,updated_at=now()
    WHERE p_player_id IN (player1_id,player2_id)
      AND competition<>'league' AND NOT result_processed
      AND status IN ('scheduled','postponed','awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation')
    RETURNING id
  ) SELECT array_agg(id) INTO cancelled_ids FROM cancelled;
  UPDATE public.darts_legs SET status='cancelled'
    WHERE match_id=ANY(cancelled_ids) AND status='in_progress';
  UPDATE public.match_confirmations SET invalidated_at=now()
    WHERE match_id=ANY(cancelled_ids) AND invalidated_at IS NULL;
  UPDATE public.challenges SET status='cancelled',updated_at=now()
    WHERE p_player_id IN (challenger_id,opponent_id) AND status IN ('pending','accepted','in_progress')
      AND NOT EXISTS (SELECT 1 FROM public.darts_matches m WHERE m.challenge_id=challenges.id AND m.status='disputed');
  UPDATE public.club_match_reservation_requests SET status='cancelled',updated_at=now(),decided_at=now()
    WHERE competition='challenge' AND p_player_id IN (player1_id,player2_id)
      AND status IN ('pending','confirmed');
  DELETE FROM public.club_match_board_bookings
    WHERE competition='challenge' AND p_player_id IN (player1_id,player2_id);

  UPDATE public.darts_admin_audit
  SET player_id=NULL,details=coalesce(details,'{}'::jsonb)||jsonb_build_object('deleted_player_id',p_player_id)
  WHERE player_id=p_player_id;

  BEGIN
    DELETE FROM public.club_players WHERE id=p_player_id;
  EXCEPTION WHEN foreign_key_violation THEN
    UPDATE public.club_players SET active=false,profile_id=NULL,ado_player_id=NULL,
      first_name='Verwijderde',last_name='speler',display_name=replacement,
      updated_at=now(),deleted_at=now()
    WHERE id=p_player_id;
    IF NOT v_keep_league THEN
      UPDATE public.league_entries SET active=false WHERE player_id=p_player_id;
      DELETE FROM public.self_signup_league WHERE player_id=p_player_id;
      DELETE FROM public.player_pins WHERE player_id=p_player_id;
    END IF;
    UPDATE public.darts_matches SET
      player1_name=CASE WHEN player1_id=p_player_id THEN replacement ELSE player1_name END,
      player2_name=CASE WHEN player2_id=p_player_id THEN replacement ELSE player2_name END
    WHERE p_player_id IN (player1_id,player2_id) AND competition<>'league';
  END;

  INSERT INTO public.darts_admin_audit(admin_id,action,details)
  VALUES(auth.uid(),'club_player_deleted',jsonb_build_object(
    'deleted_player_id',p_player_id,
    'league_identity_preserved',v_keep_league,
    'league_pin_preserved',v_keep_league,
    'cancelled_matches',coalesce(cardinality(cancelled_ids),0)
  ));
  RETURN jsonb_build_object('success',true,'league_identity_preserved',v_keep_league,
    'league_pin_preserved',v_keep_league,'cancelled_matches',coalesce(cardinality(cancelled_ids),0));
END;
$function$;
REVOKE ALL ON FUNCTION public.admin_delete_club_player(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_delete_club_player(uuid) TO authenticated;

NOTIFY pgrst,'reload schema';
COMMIT;
