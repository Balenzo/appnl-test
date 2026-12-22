-- Bal Enzo Darts V7.10.11
-- League-identiteit op basis van app-accounts (profiles), zonder club_players-profiel.
-- Ladder en Challenge blijven hun bestaande club_players-identiteit gebruiken.
-- Veiligheidsprincipe: bestaande UUID's voor League-spelers blijven behouden.
BEGIN;

-- 1. Onafhankelijke League-deelnemers. Legacy-ID's worden hieronder overgenomen;
-- nieuwe deelnemers krijgen een eigen ID en een optionele/vereiste accountkoppeling.
CREATE TABLE IF NOT EXISTS public.league_players (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id uuid NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  first_name text NOT NULL DEFAULT '',
  last_name text NOT NULL DEFAULT '',
  display_name text NOT NULL,
  ado_player_id text NULL,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS league_players_profile_id_key
  ON public.league_players(profile_id) WHERE profile_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS league_players_active_name_idx
  ON public.league_players(active, display_name);
CREATE UNIQUE INDEX IF NOT EXISTS league_players_ado_player_id_key
  ON public.league_players(ado_player_id) WHERE ado_player_id IS NOT NULL;
ALTER TABLE public.league_players DROP CONSTRAINT IF EXISTS league_players_ado_player_id_fkey;
ALTER TABLE public.league_players ADD CONSTRAINT league_players_ado_player_id_fkey
  FOREIGN KEY (ado_player_id) REFERENCES public.ado_club_players(ado_player_id) ON DELETE SET NULL;
ALTER TABLE public.league_players ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.league_players FROM PUBLIC, anon, authenticated;

-- Kopieer elke bestaande clubspeler-ID naar League-identiteit. De UUID blijft gelijk,
-- zodat gespeelde League-wedstrijden, inschrijvingen, betalingen en reservaties intact blijven.
INSERT INTO public.league_players(id, profile_id, first_name, last_name, display_name, ado_player_id, active, created_at, updated_at)
SELECT cp.id, cp.profile_id, cp.first_name, cp.last_name, cp.display_name, cp.ado_player_id,
       (cp.active AND cp.deleted_at IS NULL), cp.created_at, cp.updated_at
FROM public.club_players cp
ON CONFLICT (id) DO NOTHING;

-- Interne helper: haal een League-deelnemer op of maak hem aan op basis van app-account.
CREATE OR REPLACE FUNCTION public.v711_ensure_league_player(p_profile_id uuid)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_id uuid;
BEGIN
  IF p_profile_id IS NULL THEN RAISE EXCEPTION 'Een ingelogd app-account is vereist.'; END IF;
  INSERT INTO public.league_players(profile_id, first_name, last_name, display_name, ado_player_id, active, updated_at)
  SELECT p.id, coalesce(p.first_name,''), coalesce(p.last_name,''),
         coalesce(nullif(trim(p.display_name),''), nullif(trim(concat_ws(' ',p.first_name,p.last_name)),''), 'Speler'),
         p.ado_player_id, true, now()
  FROM public.profiles p WHERE p.id=p_profile_id
  ON CONFLICT (profile_id) WHERE profile_id IS NOT NULL
  DO UPDATE SET first_name=EXCLUDED.first_name, last_name=EXCLUDED.last_name,
                display_name=EXCLUDED.display_name, ado_player_id=EXCLUDED.ado_player_id,
                active=true, updated_at=now()
  RETURNING id INTO v_id;
  IF v_id IS NULL THEN RAISE EXCEPTION 'Je app-profiel is niet gevonden. Vul eerst je profielgegevens aan.'; END IF;
  RETURN v_id;
END;
$function$;
REVOKE ALL ON FUNCTION public.v711_ensure_league_player(uuid) FROM PUBLIC, anon, authenticated;

-- 2. League-tabellen verwijzen voortaan naar league_players.
ALTER TABLE public.league_entries DROP CONSTRAINT IF EXISTS league_entries_player_id_fkey;
ALTER TABLE public.league_entries ADD CONSTRAINT league_entries_player_id_fkey
  FOREIGN KEY (player_id) REFERENCES public.league_players(id) ON DELETE RESTRICT;
ALTER TABLE public.league_final_standings DROP CONSTRAINT IF EXISTS league_final_standings_player_id_fkey;
ALTER TABLE public.league_final_standings ADD CONSTRAINT league_final_standings_player_id_fkey
  FOREIGN KEY (player_id) REFERENCES public.league_players(id) ON DELETE RESTRICT;
ALTER TABLE public.league_player_payments DROP CONSTRAINT IF EXISTS league_player_payments_player_id_fkey;
ALTER TABLE public.league_player_payments ADD CONSTRAINT league_player_payments_player_id_fkey
  FOREIGN KEY (player_id) REFERENCES public.league_players(id) ON DELETE RESTRICT;
ALTER TABLE public.self_signup_league DROP CONSTRAINT IF EXISTS self_signup_league_player_id_fkey;
ALTER TABLE public.self_signup_league ADD CONSTRAINT self_signup_league_player_id_fkey
  FOREIGN KEY (player_id) REFERENCES public.league_players(id) ON DELETE RESTRICT;

-- 3. Gemengde match-ID's: League gebruikt league_players; Ladder/Challenge/Training blijven club_players.
ALTER TABLE public.darts_matches DROP CONSTRAINT IF EXISTS darts_matches_player1_id_fkey;
ALTER TABLE public.darts_matches DROP CONSTRAINT IF EXISTS darts_matches_player2_id_fkey;
CREATE OR REPLACE FUNCTION public.v711_guard_match_player_identity()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
BEGIN
  IF NEW.competition = 'league' THEN
    IF NEW.player1_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.league_players p WHERE p.id=NEW.player1_id) THEN
      RAISE EXCEPTION 'League-speler 1 bestaat niet in de League-deelnemers.';
    END IF;
    IF NEW.player2_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.league_players p WHERE p.id=NEW.player2_id) THEN
      RAISE EXCEPTION 'League-speler 2 bestaat niet in de League-deelnemers.';
    END IF;
  ELSIF NEW.competition IN ('ladder','challenge','practice') THEN
    IF NEW.player1_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.club_players p WHERE p.id=NEW.player1_id) THEN
      RAISE EXCEPTION 'Speler 1 bestaat niet als clubspeler.';
    END IF;
    IF NEW.player2_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.club_players p WHERE p.id=NEW.player2_id) THEN
      RAISE EXCEPTION 'Speler 2 bestaat niet als clubspeler.';
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;
DROP TRIGGER IF EXISTS v711_guard_match_player_identity ON public.darts_matches;
CREATE TRIGGER v711_guard_match_player_identity
BEFORE INSERT OR UPDATE OF competition, player1_id, player2_id ON public.darts_matches
FOR EACH ROW EXECUTE FUNCTION public.v711_guard_match_player_identity();

-- Reservation tables use the same UUID as the corresponding match. The competition column
-- selects the identity table, so Challenge reservations remain club-player based.
ALTER TABLE public.club_match_board_bookings DROP CONSTRAINT IF EXISTS club_match_board_bookings_player1_id_fkey;
ALTER TABLE public.club_match_board_bookings DROP CONSTRAINT IF EXISTS club_match_board_bookings_player2_id_fkey;
ALTER TABLE public.club_match_reservation_requests DROP CONSTRAINT IF EXISTS club_match_reservation_requests_player1_id_fkey;
ALTER TABLE public.club_match_reservation_requests DROP CONSTRAINT IF EXISTS club_match_reservation_requests_player2_id_fkey;
ALTER TABLE public.club_match_reservation_requests DROP CONSTRAINT IF EXISTS club_match_reservation_requests_proposer_player_id_fkey;
ALTER TABLE public.club_match_reservation_requests DROP CONSTRAINT IF EXISTS club_match_reservation_requests_opponent_player_id_fkey;
CREATE OR REPLACE FUNCTION public.v711_guard_reservation_player_identity()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_ids uuid[];
BEGIN
  IF NEW.competition='league' THEN
    v_ids := ARRAY[NEW.player1_id, NEW.player2_id];
    IF EXISTS (SELECT 1 FROM unnest(v_ids) x(id) WHERE x.id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.league_players lp WHERE lp.id=x.id)) THEN
      RAISE EXCEPTION 'Een League-deelnemer werd niet gevonden.';
    END IF;
    IF TG_TABLE_NAME='club_match_reservation_requests' THEN
      IF NOT EXISTS (SELECT 1 FROM public.league_players lp WHERE lp.id=NEW.proposer_player_id)
         OR NOT EXISTS (SELECT 1 FROM public.league_players lp WHERE lp.id=NEW.opponent_player_id) THEN
        RAISE EXCEPTION 'De League-reservatie bevat een onbekende deelnemer.';
      END IF;
    END IF;
  ELSIF NEW.competition='challenge' THEN
    v_ids := ARRAY[NEW.player1_id, NEW.player2_id];
    IF EXISTS (SELECT 1 FROM unnest(v_ids) x(id) WHERE x.id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.club_players cp WHERE cp.id=x.id)) THEN
      RAISE EXCEPTION 'Een Challenge-speler werd niet gevonden.';
    END IF;
    IF TG_TABLE_NAME='club_match_reservation_requests' THEN
      IF NOT EXISTS (SELECT 1 FROM public.club_players cp WHERE cp.id=NEW.proposer_player_id)
         OR NOT EXISTS (SELECT 1 FROM public.club_players cp WHERE cp.id=NEW.opponent_player_id) THEN
        RAISE EXCEPTION 'De Challenge-reservatie bevat een onbekende speler.';
      END IF;
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;
DROP TRIGGER IF EXISTS v711_guard_booking_player_identity ON public.club_match_board_bookings;
CREATE TRIGGER v711_guard_booking_player_identity BEFORE INSERT OR UPDATE OF competition,player1_id,player2_id
ON public.club_match_board_bookings FOR EACH ROW EXECUTE FUNCTION public.v711_guard_reservation_player_identity();
DROP TRIGGER IF EXISTS v711_guard_request_player_identity ON public.club_match_reservation_requests;
CREATE TRIGGER v711_guard_request_player_identity BEFORE INSERT OR UPDATE OF competition,player1_id,player2_id,proposer_player_id,opponent_player_id
ON public.club_match_reservation_requests FOR EACH ROW EXECUTE FUNCTION public.v711_guard_reservation_player_identity();

-- PIN's en matchbevestigingen kunnen zowel clubspelers (Ladder/Challenge) als League-deelnemers bevatten.
ALTER TABLE public.player_pins DROP CONSTRAINT IF EXISTS player_pins_player_id_fkey;
ALTER TABLE public.match_confirmations DROP CONSTRAINT IF EXISTS match_confirmations_player_id_fkey;
CREATE OR REPLACE FUNCTION public.v711_guard_pin_identity()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.club_players cp WHERE cp.id=NEW.player_id AND cp.active=true)
     AND NOT EXISTS (SELECT 1 FROM public.league_players lp WHERE lp.id=NEW.player_id AND lp.active=true) THEN
    RAISE EXCEPTION 'Deze speler kan geen PIN gebruiken.';
  END IF;
  RETURN NEW;
END;
$function$;
DROP TRIGGER IF EXISTS v711_guard_pin_identity ON public.player_pins;
CREATE TRIGGER v711_guard_pin_identity BEFORE INSERT OR UPDATE OF player_id ON public.player_pins
FOR EACH ROW EXECUTE FUNCTION public.v711_guard_pin_identity();

-- Matchbevestigingen blijven leesbaar voor de gekoppelde League-accountspeler.
DROP POLICY IF EXISTS "Read match confirmations" ON public.match_confirmations;
CREATE POLICY "Read match confirmations" ON public.match_confirmations FOR SELECT TO authenticated
USING (
  public.is_darts_admin()
  OR EXISTS (
    SELECT 1 FROM public.darts_matches m
    WHERE m.id=match_confirmations.match_id
      AND (
        (m.competition='league' AND EXISTS (SELECT 1 FROM public.league_players lp
          WHERE lp.id IN (m.player1_id,m.player2_id) AND lp.profile_id=auth.uid()))
        OR (m.competition<>'league' AND EXISTS (SELECT 1 FROM public.club_players cp
          WHERE cp.id IN (m.player1_id,m.player2_id) AND cp.profile_id=auth.uid()))
      )
  )
);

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
      IF NOT EXISTS (SELECT 1 FROM public.self_signup_league WHERE season_id=s.id AND player_id=v_player)
         AND (SELECT count(*) FROM public.self_signup_league q JOIN public.league_players lp ON lp.id=q.player_id
              WHERE q.season_id=s.id AND lp.active=true)>=32 THEN
        RAISE EXCEPTION 'De League zit vol (32 spelers).';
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
    'enrolled',CASE WHEN s.status='draft' THEN (EXISTS(SELECT 1 FROM public.self_signup_league q WHERE q.season_id=s.id AND q.player_id=v_me) OR EXISTS(SELECT 1 FROM public.league_entries e WHERE e.season_id=s.id AND e.player_id=v_me AND e.active))
      ELSE EXISTS(SELECT 1 FROM public.league_entries e WHERE e.season_id=s.id AND e.player_id=v_me AND e.active) END,
    'can_join',auth.uid() IS NOT NULL AND v_has_profile AND s.status='draft'
      AND EXISTS(SELECT 1 FROM public.self_signup_seasons a WHERE a.season_id=s.id)
      AND NOT EXISTS(SELECT 1 FROM public.league_entries e WHERE e.season_id=s.id AND e.player_id=v_me AND e.active)
      AND NOT EXISTS(SELECT 1 FROM public.league_divisions d WHERE d.season_id=s.id)
      AND NOT EXISTS(SELECT 1 FROM public.league_rounds r WHERE r.season_id=s.id)
      AND EXISTS(SELECT 1 FROM public.competition_settings c WHERE c.competition='league' AND c.enabled)
      AND (s.end_date IS NULL OR s.end_date >= (now() AT TIME ZONE 'Europe/Brussels')::date),
    'players',coalesce((SELECT jsonb_agg(jsonb_build_object('player_name',x.display_name) ORDER BY x.display_name) FROM (
      SELECT lp.display_name FROM public.self_signup_league q JOIN public.league_players lp ON lp.id=q.player_id AND lp.active=true
        WHERE q.season_id=s.id AND s.status='draft'
      UNION SELECT lp.display_name FROM public.league_entries e JOIN public.league_players lp ON lp.id=e.player_id AND lp.active=true
        WHERE e.season_id=s.id AND e.active=true AND s.status IN ('draft','active')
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

CREATE OR REPLACE FUNCTION public.app_withdraw_from_draft_league()
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_player uuid; v_season uuid; v_deleted integer:=0; v_updated integer:=0;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  SELECT id INTO v_player FROM public.league_players WHERE profile_id=auth.uid() AND active;
  IF v_player IS NULL THEN RAISE EXCEPTION 'Je League-account is niet gevonden.'; END IF;
  SELECT id INTO v_season FROM public.competition_seasons WHERE competition='league' AND status='draft'
    ORDER BY start_date ASC NULLS LAST,created_at DESC LIMIT 1 FOR UPDATE;
  IF v_season IS NULL THEN RAISE EXCEPTION 'De League is al gestart of er is geen voorbereide League.'; END IF;
  DELETE FROM public.self_signup_league WHERE season_id=v_season AND player_id=v_player;
  GET DIAGNOSTICS v_deleted=ROW_COUNT;
  UPDATE public.league_entries SET active=false WHERE season_id=v_season AND player_id=v_player AND active=true;
  GET DIAGNOSTICS v_updated=ROW_COUNT;
  IF v_deleted=0 AND v_updated=0 THEN RAISE EXCEPTION 'Je bent niet ingeschreven voor deze League.'; END IF;
  RETURN jsonb_build_object('success',true,'withdrawn',true,'message','Je bent uitgeschreven voor de League.');
END;
$function$;
GRANT EXECUTE ON FUNCTION public.app_withdraw_from_draft_league() TO authenticated;



-- Geeft de accountgebaseerde League-deelnemer terug en, alleen indien aanwezig,
-- het afzonderlijke clubspelersprofiel voor Challenge-functionaliteit.
CREATE OR REPLACE FUNCTION public.app_get_my_competition_players()
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_league_id uuid; v_league_name text; v_club jsonb;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  v_league_id := public.v711_ensure_league_player(auth.uid());
  SELECT display_name INTO v_league_name FROM public.league_players WHERE id=v_league_id;
  SELECT jsonb_build_object('player_id',cp.id,'player_name',cp.display_name,'active',cp.active,
      'has_pin',EXISTS(SELECT 1 FROM public.player_pins pp WHERE pp.player_id=cp.id))
    INTO v_club
  FROM public.club_players cp WHERE cp.profile_id=auth.uid() AND cp.active=true LIMIT 1;
  RETURN jsonb_build_object(
    'league_player',jsonb_build_object('player_id',v_league_id,'player_name',v_league_name,
       'has_pin',EXISTS(SELECT 1 FROM public.player_pins pp WHERE pp.player_id=v_league_id)),
    'club_player',v_club
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_my_competition_players() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_get_my_competition_players() TO authenticated;

-- App-accountspelers kunnen zelf een 4-cijferige tablet-PIN instellen. Deze PIN is
-- onafhankelijk van club_players en gebruikt dezelfde rate-limited verificatie als de andere competities.
CREATE OR REPLACE FUNCTION public.app_set_my_league_pin(p_pin text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_player uuid;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Niet ingelogd.'; END IF;
  IF p_pin IS NULL OR p_pin !~ '^[0-9]{4}$' THEN RAISE EXCEPTION 'De pincode moet uit vier cijfers bestaan.'; END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  v_player := public.v711_ensure_league_player(auth.uid());
  INSERT INTO public.player_pins(player_id,pin_hash,failed_attempts,locked_until,must_change_pin,updated_at)
  VALUES(v_player,extensions.crypt(p_pin,extensions.gen_salt('bf',12)),0,NULL,false,now())
  ON CONFLICT(player_id) DO UPDATE SET pin_hash=EXCLUDED.pin_hash,failed_attempts=0,locked_until=NULL,
    must_change_pin=false,pin_version=public.player_pins.pin_version+1,updated_at=now();
  UPDATE public.match_confirmations mc SET invalidated_at=now()
  WHERE mc.player_id=v_player AND mc.invalidated_at IS NULL
    AND EXISTS(SELECT 1 FROM public.darts_matches m WHERE m.id=mc.match_id
      AND m.status IN ('awaiting_start_confirmation','awaiting_result_confirmation'));
  RETURN jsonb_build_object('success',true,'has_pin',true);
END;
$function$;
REVOKE ALL ON FUNCTION public.app_set_my_league_pin(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_set_my_league_pin(text) TO authenticated;

CREATE OR REPLACE FUNCTION public.get_league_standings(p_division_id uuid)
 RETURNS TABLE("position" bigint, player_id uuid, player_name text, avatar_url text, active boolean, matches_played bigint, matches_won bigint, matches_lost bigint, legs_won bigint, legs_lost bigint, leg_difference bigint, points_adjustment integer, points bigint, head_to_head_points bigint, zone text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_season_id uuid;
    v_division_number integer;
    v_first_division integer;
    v_last_division integer;

    v_settings jsonb;

    v_win_points integer;
    v_loss_points integer;
    v_promotion_count integer;
    v_relegation_count integer;

BEGIN

    -- Divisie en instellingen ophalen

    SELECT
        d.season_id,
        d.division_number,
        cs.settings || s.settings

    INTO
        v_season_id,
        v_division_number,
        v_settings

    FROM public.league_divisions d

    JOIN public.competition_seasons s
        ON s.id = d.season_id

    JOIN public.competition_settings cs
        ON cs.competition = s.competition

    WHERE d.id = p_division_id
    AND s.competition = 'league'
    AND (
        s.status <> 'draft'
        OR public.is_darts_admin()
    );

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Divisie niet beschikbaar.';
    END IF;

    -- Puntensysteem

    v_win_points := COALESCE(
        (v_settings ->> 'win_points')::integer,
        2
    );

    v_loss_points := COALESCE(
        (v_settings ->> 'loss_points')::integer,
        0
    );

    v_promotion_count := GREATEST(
        0,
        COALESCE(
            (v_settings ->>
                'promotion_count')::integer,
            2
        )
    );

    v_relegation_count := GREATEST(
        0,
        COALESCE(
            (v_settings ->>
                'relegation_count')::integer,
            2
        )
    );

    -- Hoogste en laagste divisie bepalen

    SELECT
        min(d.division_number),
        max(d.division_number)

    INTO
        v_first_division,
        v_last_division

    FROM public.league_divisions d
    WHERE d.season_id = v_season_id;

    RETURN QUERY

    WITH eligible_matches AS (

        SELECT m.*

        FROM public.darts_matches m

        WHERE m.competition = 'league'
        AND m.season_id = v_season_id
        AND m.division_id = p_division_id
        AND m.status IN ('completed', 'forfeit')
        AND m.result_processed = true
        AND m.result_confirmed_at IS NOT NULL
        AND m.winner_side IN (1, 2)

    ),

    player_results AS (

        -- Resultaten speler 1

        SELECT
            m.player1_id AS pid,
            m.player2_id AS opponent_id,
            m.player1_legs AS lf,
            m.player2_legs AS la,
            m.winner_side = 1 AS won

        FROM eligible_matches m

        UNION ALL

        -- Resultaten speler 2

        SELECT
            m.player2_id,
            m.player1_id,
            m.player2_legs,
            m.player1_legs,
            m.winner_side = 2

        FROM eligible_matches m

    ),

    totals AS (

        SELECT
            e.player_id AS pid,
            cp.display_name AS pname,
            p.avatar_url AS photo,
            (e.active AND cp.active) AS is_active,

            count(r.pid) AS played,

            count(r.pid) FILTER (
                WHERE r.won = true
            ) AS wins,

            count(r.pid) FILTER (
                WHERE r.won = false
            ) AS losses,

            COALESCE(sum(r.lf), 0) AS legs_for,

            COALESCE(sum(r.la), 0) AS legs_against,

            COALESCE(sum(r.lf), 0)
            - COALESCE(sum(r.la), 0)
                AS leg_diff,

            e.points_adjustment AS adjustment,

            (
                count(r.pid) FILTER (
                    WHERE r.won = true
                ) * v_win_points

                +

                count(r.pid) FILTER (
                    WHERE r.won = false
                ) * v_loss_points

                + e.points_adjustment

            ) AS total_points

        FROM public.league_entries e

        JOIN public.league_players cp
            ON cp.id = e.player_id

        LEFT JOIN public.profiles p
            ON p.id = cp.profile_id

        LEFT JOIN player_results r
            ON r.pid = e.player_id

        WHERE e.season_id = v_season_id
        AND e.division_id = p_division_id

        GROUP BY
            e.player_id,
            cp.display_name,
            p.avatar_url,
            e.active,
            cp.active,
            e.points_adjustment

    ),

    -- Onderlinge resultaten bij gelijke stand

    head_to_head AS (

        SELECT
            t.*,

            COALESCE(
                (
                    SELECT sum(
                        CASE
                            WHEN r.won
                                THEN v_win_points
                            ELSE v_loss_points
                        END
                    )

                    FROM player_results r

                    JOIN totals opponent
                        ON opponent.pid =
                            r.opponent_id

                    WHERE r.pid = t.pid
                    AND opponent.total_points =
                        t.total_points
                    AND opponent.leg_diff =
                        t.leg_diff
                ),
                0
            ) AS h2h

        FROM totals t

    ),

    ranked AS (

        SELECT
            h.*,

            rank() OVER (
                ORDER BY
                    h.is_active DESC,
                    h.total_points DESC,
                    h.leg_diff DESC,
                    h.h2h DESC
            ) AS rank_position,

            count(*) FILTER (
                WHERE h.is_active
            ) OVER () AS total_active_players

        FROM head_to_head h

    ),

    ranked_with_ties AS (

        SELECT
            r.*,

            count(*) OVER (
                PARTITION BY r.rank_position
            ) AS tied_players

        FROM ranked r

    )

    SELECT
        r.rank_position,
        r.pid,
        r.pname,
        r.photo,
        r.is_active,
        r.played,
        r.wins,
        r.losses,
        r.legs_for,
        r.legs_against,
        r.leg_diff,
        r.adjustment,
        r.total_points,
        r.h2h,

        CASE

            WHEN NOT r.is_active
                THEN 'withdrawn'

            -- Gedeelde positie op promotiegrens

            WHEN v_division_number >
                v_first_division

                AND r.rank_position <=
                    v_promotion_count

                AND r.rank_position
                    + r.tied_players - 1
                    > v_promotion_count

                THEN 'undecided'

            -- Gedeelde positie op degradatiegrens

            WHEN v_division_number <
                v_last_division

                AND r.rank_position <=
                    r.total_active_players
                    - v_relegation_count

                AND r.rank_position
                    + r.tied_players - 1
                    > r.total_active_players
                    - v_relegation_count

                THEN 'undecided'

            -- Promotiezone

            WHEN v_division_number >
                v_first_division

                AND r.rank_position <=
                    v_promotion_count

                THEN 'promotion'

            -- Degradatiezone

            WHEN v_division_number <
                v_last_division

                AND r.rank_position >
                    r.total_active_players
                    - v_relegation_count

                THEN 'relegation'

            ELSE 'safe'

        END::text

    FROM ranked_with_ties r

    ORDER BY
        r.rank_position,
        r.pname,
        r.pid;

END;
$function$;


CREATE OR REPLACE FUNCTION public.generate_league_schedule(p_season_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_settings jsonb;
    v_start_date date;
    v_end_date date;

    v_round_days integer;
    v_starting_score integer;
    v_best_of integer;
    v_double_out boolean;

    v_division record;
    v_players uuid[];
    v_player_count integer;
    v_array_size integer;

    v_round integer;
    v_total_rounds integer := 0;
    v_division_rounds integer;

    v_round_id uuid;
    v_round_start date;
    v_round_end date;

    v_player1 uuid;
    v_player2 uuid;
    v_last_player uuid;

    v_i integer;
    v_j integer;

    v_match_count integer := 0;
    v_division_count integer := 0;

BEGIN

    -- Seizoen vergrendelen

    SELECT
        cs.settings || s.settings,
        s.start_date,
        s.end_date

    INTO
        v_settings,
        v_start_date,
        v_end_date

    FROM public.competition_seasons s

    JOIN public.competition_settings cs
        ON cs.competition = s.competition

    WHERE s.id = p_season_id
    AND s.competition = 'league'
    AND s.status IN ('draft', 'active')
    AND cs.enabled = true

    FOR UPDATE OF s;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Geen geldig League-seizoen gevonden.';
    END IF;

    IF v_start_date IS NULL THEN
        RAISE EXCEPTION
            'Het seizoen heeft geen startdatum.';
    END IF;

    -- Dubbele kalender voorkomen

    IF EXISTS (
        SELECT 1
        FROM public.league_rounds
        WHERE season_id = p_season_id
    ) OR EXISTS (
        SELECT 1
        FROM public.darts_matches
        WHERE season_id = p_season_id
        AND competition = 'league'
    ) THEN
        RAISE EXCEPTION
            'Er bestaat reeds een wedstrijdkalender.';
    END IF;

    -- Instellingen ophalen

    v_round_days := COALESCE(
        (v_settings ->> 'round_days')::integer,
        14
    );

    v_starting_score := COALESCE(
        (v_settings ->> 'starting_score')::integer,
        501
    );

    v_best_of := COALESCE(
        (v_settings ->> 'best_of')::integer,
        9
    );

    v_double_out := COALESCE(
        (v_settings ->> 'double_out')::boolean,
        true
    );

    IF v_round_days < 1 THEN
        RAISE EXCEPTION
            'Ongeldige duur van de speelronde.';
    END IF;

    -- Divisies controleren

    FOR v_division IN

        SELECT *
        FROM public.league_divisions
        WHERE season_id = p_season_id
        ORDER BY division_number

    LOOP

        SELECT count(*)
        INTO v_player_count

        FROM public.league_entries e

        JOIN public.league_players cp
            ON cp.id = e.player_id

        WHERE e.season_id = p_season_id
        AND e.division_id = v_division.id
        AND e.active = true
        AND cp.active = true;

        IF v_player_count < 2 THEN
            RAISE EXCEPTION
                'Divisie % heeft te weinig spelers.',
                v_division.name;
        END IF;

        IF v_player_count > v_division.max_players THEN
            RAISE EXCEPTION
                'Divisie % heeft te veel spelers.',
                v_division.name;
        END IF;

        v_division_rounds :=
            CASE
                WHEN v_player_count % 2 = 0
                    THEN v_player_count - 1
                ELSE v_player_count
            END;

        v_total_rounds := GREATEST(
            v_total_rounds,
            v_division_rounds
        );

        v_division_count :=
            v_division_count + 1;

    END LOOP;

    IF v_division_count = 0 THEN
        RAISE EXCEPTION
            'Er zijn nog geen divisies aangemaakt.';
    END IF;

    -- Seizoensduur controleren

    IF v_end_date IS NOT NULL
       AND (
           v_start_date
           + v_total_rounds * v_round_days - 1
       ) > v_end_date
    THEN
        RAISE EXCEPTION
            'Het seizoen is te kort voor alle wedstrijden.';
    END IF;

    -- Speelrondes aanmaken

    FOR v_round IN 1..v_total_rounds LOOP

        v_round_start :=
            v_start_date
            + (v_round - 1) * v_round_days;

        v_round_end :=
            v_round_start + v_round_days - 1;

        INSERT INTO public.league_rounds (
            season_id,
            round_number,
            start_date,
            end_date,
            status
        )
        VALUES (
            p_season_id,
            v_round,
            v_round_start,
            v_round_end,
            'draft'
        );

    END LOOP;

    -- Wedstrijden per divisie genereren

    FOR v_division IN

        SELECT *
        FROM public.league_divisions
        WHERE season_id = p_season_id
        ORDER BY division_number

    LOOP

        SELECT array_agg(
            e.player_id
            ORDER BY
                e.seed_position NULLS LAST,
                cp.display_name,
                e.player_id
        )

        INTO v_players

        FROM public.league_entries e

        JOIN public.league_players cp
            ON cp.id = e.player_id

        WHERE e.season_id = p_season_id
        AND e.division_id = v_division.id
        AND e.active = true
        AND cp.active = true;

        v_player_count :=
            cardinality(v_players);

        -- Bij oneven aantal een vrije speler voorzien

        IF v_player_count % 2 = 1 THEN
            v_players := array_append(
                v_players,
                NULL::uuid
            );
        END IF;

        v_array_size :=
            cardinality(v_players);

        -- Round-robin wedstrijdgeneratie

        FOR v_round IN 1..(v_array_size - 1) LOOP

            SELECT id, end_date

            INTO v_round_id, v_round_end

            FROM public.league_rounds

            WHERE season_id = p_season_id
            AND round_number = v_round;

            FOR v_i IN 1..(v_array_size / 2) LOOP

                v_player1 := v_players[v_i];

                v_player2 :=
                    v_players[
                        v_array_size - v_i + 1
                    ];

                -- Vrije speler overslaan

                IF v_player1 IS NULL
                   OR v_player2 IS NULL
                THEN
                    CONTINUE;
                END IF;

                INSERT INTO public.darts_matches (
                    competition,
                    season_id,
                    league_round_id,
                    division_id,
                    player1_id,
                    player2_id,
                    player1_name,
                    player2_name,
                    starting_score,
                    best_of,
                    double_out,
                    status,
                    deadline_at,
                    requires_confirmation,
                    count_statistics
                )
                SELECT
                    'league',
                    p_season_id,
                    v_round_id,
                    v_division.id,
                    p1.id,
                    p2.id,
                    p1.display_name,
                    p2.display_name,
                    v_starting_score,
                    v_best_of,
                    v_double_out,
                    'scheduled',
                    (
                        (v_round_end + 1)::timestamp
                        AT TIME ZONE 'Europe/Brussels'
                    ) - interval '1 second',
                    true,
                    true

                FROM public.league_players p1
                CROSS JOIN public.league_players p2

                WHERE p1.id = v_player1
                AND p2.id = v_player2;

                v_match_count :=
                    v_match_count + 1;

            END LOOP;

            -- Spelers roteren
            -- Eerste speler blijft op dezelfde plaats

            v_last_player :=
                v_players[v_array_size];

            v_j := v_array_size;

            WHILE v_j > 2 LOOP

                v_players[v_j] :=
                    v_players[v_j - 1];

                v_j := v_j - 1;

            END LOOP;

            v_players[2] := v_last_player;

        END LOOP;

    END LOOP;

    RETURN jsonb_build_object(
        'success', true,
        'season_id', p_season_id,
        'divisions', v_division_count,
        'rounds', v_total_rounds,
        'matches_created', v_match_count,
        'start_date', v_start_date,
        'calculated_end_date',
            v_start_date
            + v_total_rounds * v_round_days - 1
    );

END;
$function$;


CREATE OR REPLACE FUNCTION public.run_self_signup_starts()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  s record;
  today date := (now() AT TIME ZONE 'Europe/Brussels')::date;
  division_count integer;
  invalid_divisions integer;
  rounds integer;
  started integer := 0;
BEGIN
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  FOR s IN
    SELECT season.*, (c.settings || season.settings) AS rules
    FROM public.competition_seasons season
    JOIN public.self_signup_seasons a ON a.season_id=season.id
    JOIN public.competition_settings c ON c.competition=season.competition AND c.enabled
    WHERE season.status='draft' AND season.start_date<=today
      AND (season.end_date IS NULL OR season.end_date>=today)
    ORDER BY season.start_date, season.id
  LOOP
    IF EXISTS (SELECT 1 FROM public.competition_seasons WHERE competition=s.competition AND status='active') THEN CONTINUE; END IF;
    IF s.competition='ladder' THEN
      IF (SELECT count(*) FROM public.ladder_entries e JOIN public.club_players c ON c.id=e.player_id
          WHERE e.season_id=s.id AND e.active AND c.active)<2 THEN CONTINUE; END IF;
    ELSE
      IF NOT EXISTS (SELECT 1 FROM public.league_rounds WHERE season_id=s.id) THEN
        SELECT count(*), count(*) FILTER (WHERE participants.total NOT BETWEEN 2 AND d.max_players),
               max(CASE WHEN participants.total % 2=0 THEN participants.total-1 ELSE participants.total END)
          INTO division_count,invalid_divisions,rounds
        FROM public.league_divisions d
        CROSS JOIN LATERAL (
          SELECT count(*) AS total FROM public.league_entries e
          JOIN public.league_players c ON c.id=e.player_id
          WHERE e.division_id=d.id AND e.active AND c.active
        ) participants
        WHERE d.season_id=s.id;
        IF division_count=0 OR invalid_divisions>0 THEN CONTINUE; END IF;
        IF s.end_date IS NOT NULL AND s.start_date+rounds*coalesce((s.rules->>'round_days')::integer,14)-1>s.end_date THEN
          CONTINUE;
        END IF;
        PERFORM public.generate_league_schedule(s.id);
      END IF;
    END IF;
    UPDATE public.competition_seasons SET status='active' WHERE id=s.id;
    started := started+1;
  END LOOP;
  RETURN started;
END;
$function$;


CREATE OR REPLACE FUNCTION public.admin_save_league_entry(p_season_id uuid, p_player_id uuid, p_division_id uuid, p_active boolean DEFAULT true, p_seed_position integer DEFAULT NULL::integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
s public.competition_seasons%ROWTYPE; cap integer;
BEGIN
 IF NOT public.is_darts_admin() THEN RAISE EXCEPTION 'Geen beheerdersrechten.'; END IF;
 PERFORM pg_advisory_xact_lock(827364293::bigint);
 SELECT * INTO s FROM public.competition_seasons WHERE id=p_season_id AND status IN ('draft') AND competition='league' FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Seizoen niet beschikbaar.'; END IF;
 IF EXISTS(SELECT 1 FROM public.league_rounds WHERE season_id=s.id) THEN RAISE EXCEPTION 'Kalender bestaat reeds.'; END IF;
 IF p_active IS NULL OR p_seed_position<1 THEN RAISE EXCEPTION 'Ongeldige inschrijving.'; END IF;
 SELECT max_players INTO cap FROM public.league_divisions WHERE id=p_division_id AND season_id=s.id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Divisie niet gevonden.'; END IF;
 IF p_active AND NOT EXISTS(SELECT 1 FROM public.league_players WHERE id=p_player_id AND active) THEN RAISE EXCEPTION 'Speler niet actief.'; END IF;
 IF p_active AND (SELECT count(*) FROM public.league_entries WHERE division_id=p_division_id AND active AND player_id<>p_player_id)>=cap THEN RAISE EXCEPTION 'Divisie vol.'; END IF;
 INSERT INTO public.league_entries(season_id,player_id,division_id,active,seed_position) VALUES(s.id,p_player_id,p_division_id,p_active,p_seed_position) ON CONFLICT(season_id,player_id) DO UPDATE SET division_id=excluded.division_id,active=excluded.active,seed_position=excluded.seed_position;
 INSERT INTO public.darts_admin_audit(admin_id,action,details) VALUES(auth.uid(),'league_entry_saved',jsonb_build_object('season_id',s.id,'player_id',p_player_id,'division_id',p_division_id,'active',p_active));
 RETURN jsonb_build_object('success',true);
END;
$function$;


CREATE OR REPLACE FUNCTION public.admin_batch_enroll_players(p_season_id uuid, p_player_ids uuid[], p_division_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  season public.competition_seasons%ROWTYPE;
  player_id_selected uuid;
  added integer := 0;
  skipped integer := 0;
BEGIN
  IF NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  IF cardinality(p_player_ids) IS NULL OR cardinality(p_player_ids) NOT BETWEEN 1 AND 500
     OR array_position(p_player_ids,NULL::uuid) IS NOT NULL THEN
    RAISE EXCEPTION 'Selecteer 1 tot 500 spelers.';
  END IF;

  PERFORM pg_advisory_xact_lock(827364293::bigint);
  SELECT * INTO season FROM public.competition_seasons WHERE id=p_season_id FOR UPDATE;
  IF NOT FOUND OR NOT (
    (season.competition='ladder' AND season.status IN ('draft','active') AND p_division_id IS NULL)
    OR (season.competition='league' AND season.status='draft' AND p_division_id IS NOT NULL)
  ) THEN
    RAISE EXCEPTION 'Dit seizoen of deze reeks is niet beschikbaar voor inschrijvingen.';
  END IF;
  IF p_division_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.league_divisions WHERE id=p_division_id AND season_id=season.id
  ) THEN
    RAISE EXCEPTION 'Reeks niet gevonden in dit seizoen.';
  END IF;

  FOREACH player_id_selected IN ARRAY p_player_ids LOOP
    IF season.competition='ladder' THEN
      IF EXISTS (SELECT 1 FROM public.ladder_entries
        WHERE season_id=season.id AND player_id=player_id_selected AND active) THEN
        skipped := skipped+1;
        CONTINUE;
      END IF;
      PERFORM public.admin_save_ladder_entry(season.id,player_id_selected,true);
    ELSE
      IF EXISTS (SELECT 1 FROM public.league_entries
        WHERE season_id=season.id AND player_id=player_id_selected AND active) THEN
        skipped := skipped+1;
        CONTINUE;
      END IF;
      PERFORM public.admin_save_league_entry(season.id,player_id_selected,p_division_id,true,NULL);
    END IF;
    added := added+1;
  END LOOP;
  RETURN jsonb_build_object('success',true,'added',added,'skipped',skipped);
END;
$function$;


CREATE OR REPLACE FUNCTION public.admin_remove_league_signup_player(p_season_id uuid, p_player_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE removed_signup integer:=0; removed_entry integer:=0;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  PERFORM 1 FROM public.competition_seasons
  WHERE id=p_season_id AND competition='league' AND status='draft'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Alleen spelers uit een League-draft kunnen worden verwijderd.'; END IF;
  IF EXISTS (SELECT 1 FROM public.league_rounds WHERE season_id=p_season_id)
     OR EXISTS (SELECT 1 FROM public.darts_matches WHERE season_id=p_season_id) THEN
    RAISE EXCEPTION 'Deze League heeft al rondes of wedstrijden. De inschrijving wordt niet verwijderd om de historiek te beschermen.';
  END IF;

  DELETE FROM public.self_signup_league
  WHERE season_id=p_season_id AND player_id=p_player_id;
  GET DIAGNOSTICS removed_signup=ROW_COUNT;

  DELETE FROM public.league_player_payments
  WHERE season_id=p_season_id AND player_id=p_player_id;

  DELETE FROM public.league_entries
  WHERE season_id=p_season_id AND player_id=p_player_id;
  GET DIAGNOSTICS removed_entry=ROW_COUNT;

  IF removed_signup=0 AND removed_entry=0 THEN
    RAISE EXCEPTION 'Deze speler staat niet ingeschreven in deze League-draft.';
  END IF;

  INSERT INTO public.darts_admin_audit(admin_id,action,details)
  VALUES(auth.uid(),'league_signup_removed',jsonb_build_object(
    'season_id',p_season_id,'player_id',p_player_id,
    'removed_self_signup',removed_signup,'removed_league_entry',removed_entry,
    'profile_preserved',true
  ));
  RETURN jsonb_build_object('success',true,'profile_preserved',true);
END;
$function$;


CREATE OR REPLACE FUNCTION public.admin_get_league_payment_data(p_season_id uuid DEFAULT NULL::uuid, p_division_id uuid DEFAULT NULL::uuid, p_status text DEFAULT 'all'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_season_id uuid;
  v_status text := COALESCE(p_status, 'all');
  v_seasons jsonb;
  v_divisions jsonb;
  v_payments jsonb;
  v_total integer;
  v_paid integer;
  v_unpaid integer;
  v_paid_amount numeric(10,2);
BEGIN
  IF auth.uid() IS NULL OR NOT COALESCE(public.is_darts_admin(), false) THEN
    RAISE EXCEPTION 'Alleen beheerders kunnen League-betalingen bekijken.';
  END IF;
  IF v_status NOT IN ('all', 'paid', 'unpaid') THEN
    RAISE EXCEPTION 'Ongeldig betalingsfilter.';
  END IF;

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', s.id, 'name', s.name, 'status', s.status,
    'start_date', s.start_date, 'end_date', s.end_date
  ) ORDER BY (s.status = 'active') DESC, s.start_date DESC NULLS LAST, s.name), '[]'::jsonb)
  INTO v_seasons
  FROM public.competition_seasons s
  WHERE s.competition = 'league';

  IF p_season_id IS NULL THEN
    SELECT s.id INTO v_season_id
    FROM public.competition_seasons s
    WHERE s.competition = 'league'
    ORDER BY (s.status = 'active') DESC, (s.status = 'draft') DESC,
             s.start_date DESC NULLS LAST, s.name DESC
    LIMIT 1;
  ELSE
    SELECT s.id INTO v_season_id
    FROM public.competition_seasons s
    WHERE s.id = p_season_id AND s.competition = 'league';
    IF v_season_id IS NULL THEN RAISE EXCEPTION 'League-seizoen niet gevonden.'; END IF;
  END IF;

  IF v_season_id IS NULL THEN
    RETURN jsonb_build_object(
      'seasons', v_seasons, 'selected_season_id', NULL,
      'divisions', '[]'::jsonb, 'payments', '[]'::jsonb,
      'summary', jsonb_build_object('total', 0, 'paid', 0, 'unpaid', 0, 'paid_amount_eur', 0)
    );
  END IF;

  -- Herstel eventuele ontbrekende betaalregels zonder bestaande betalingen te overschrijven.
  INSERT INTO public.league_player_payments(season_id, player_id, amount_eur)
  SELECT e.season_id, e.player_id, 10.00
  FROM public.league_entries e
  WHERE e.season_id = v_season_id
  ON CONFLICT (season_id, player_id) DO NOTHING;

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', d.id, 'name', d.name, 'division_number', d.division_number
  ) ORDER BY d.division_number), '[]'::jsonb)
  INTO v_divisions
  FROM public.league_divisions d
  WHERE d.season_id = v_season_id;

  SELECT
    count(*)::integer,
    count(*) FILTER (WHERE pay.paid_at IS NOT NULL)::integer,
    count(*) FILTER (WHERE pay.paid_at IS NULL)::integer,
    COALESCE(sum(CASE WHEN pay.paid_at IS NOT NULL THEN pay.amount_eur ELSE 0 END), 0)::numeric(10,2)
  INTO v_total, v_paid, v_unpaid, v_paid_amount
  FROM public.league_entries e
  JOIN public.league_players cp ON cp.id = e.player_id
  LEFT JOIN public.league_divisions d ON d.id = e.division_id
  LEFT JOIN public.league_player_payments pay
    ON pay.season_id = e.season_id AND pay.player_id = e.player_id
  WHERE e.season_id = v_season_id
    AND (p_division_id IS NULL OR e.division_id = p_division_id);

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'player_id', e.player_id,
    'player_name', COALESCE(cp.display_name, concat_ws(' ', cp.first_name, cp.last_name)),
    'division_id', e.division_id,
    'division_name', d.name,
    'division_number', d.division_number,
    'active', e.active,
    'amount_eur', COALESCE(pay.amount_eur, 10.00),
    'paid_at', pay.paid_at,
    'paid', (pay.paid_at IS NOT NULL),
    'notes', pay.notes
  ) ORDER BY d.division_number NULLS LAST, cp.display_name, e.player_id), '[]'::jsonb)
  INTO v_payments
  FROM public.league_entries e
  JOIN public.league_players cp ON cp.id = e.player_id
  LEFT JOIN public.league_divisions d ON d.id = e.division_id
  LEFT JOIN public.league_player_payments pay
    ON pay.season_id = e.season_id AND pay.player_id = e.player_id
  WHERE e.season_id = v_season_id
    AND (p_division_id IS NULL OR e.division_id = p_division_id)
    AND (v_status = 'all' OR (v_status = 'paid' AND pay.paid_at IS NOT NULL)
      OR (v_status = 'unpaid' AND pay.paid_at IS NULL));

  RETURN jsonb_build_object(
    'seasons', v_seasons,
    'selected_season_id', v_season_id,
    'divisions', v_divisions,
    'payments', v_payments,
    'summary', jsonb_build_object(
      'total', COALESCE(v_total, 0), 'paid', COALESCE(v_paid, 0),
      'unpaid', COALESCE(v_unpaid, 0), 'paid_amount_eur', COALESCE(v_paid_amount, 0)
    )
  );
END;
$function$;


CREATE OR REPLACE FUNCTION public.admin_set_league_payment(p_season_id uuid, p_player_id uuid, p_paid boolean, p_paid_at date DEFAULT NULL::date, p_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_paid_at date;
BEGIN
  IF auth.uid() IS NULL OR NOT COALESCE(public.is_darts_admin(), false) THEN
    RAISE EXCEPTION 'Alleen beheerders kunnen League-betalingen wijzigen.';
  END IF;
  IF p_season_id IS NULL OR p_player_id IS NULL OR p_paid IS NULL THEN
    RAISE EXCEPTION 'Seizoen, speler en betaalstatus zijn verplicht.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.league_entries e
    JOIN public.competition_seasons s ON s.id = e.season_id AND s.competition = 'league'
    WHERE e.season_id = p_season_id AND e.player_id = p_player_id
  ) THEN
    RAISE EXCEPTION 'Deze speler is niet ingeschreven in dit League-seizoen.';
  END IF;

  v_paid_at := CASE WHEN p_paid
    THEN COALESCE(p_paid_at, (now() AT TIME ZONE 'Europe/Brussels')::date)
    ELSE NULL
  END;

  INSERT INTO public.league_player_payments(
    season_id, player_id, amount_eur, paid_at, paid_by, notes, updated_at
  ) VALUES (
    p_season_id, p_player_id, 10.00, v_paid_at,
    CASE WHEN p_paid THEN auth.uid() ELSE NULL END,
    NULLIF(trim(p_notes), ''), now()
  )
  ON CONFLICT (season_id, player_id) DO UPDATE
  SET amount_eur = 10.00,
      paid_at = EXCLUDED.paid_at,
      paid_by = EXCLUDED.paid_by,
      notes = EXCLUDED.notes,
      updated_at = now();

  RETURN jsonb_build_object(
    'success', true, 'player_id', p_player_id,
    'paid', p_paid, 'paid_at', v_paid_at, 'amount_eur', 10.00
  );
END;
$function$;


CREATE OR REPLACE FUNCTION public.admin_get_league_signup_players(p_season_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_result jsonb;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN RAISE EXCEPTION 'Geen beheerdersrechten.'; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.competition_seasons WHERE id=p_season_id AND competition='league' AND status='draft') THEN
    RAISE EXCEPTION 'Alleen inschrijvingen van een League-draft kunnen hier worden beheerd.';
  END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object('player_id',q.player_id,'display_name',q.display_name,'source',q.source)
    ORDER BY q.display_name),'[]'::jsonb) INTO v_result
  FROM (
    SELECT DISTINCT ON (lp.id) lp.id AS player_id,lp.display_name,'self_signup'::text AS source
      FROM public.self_signup_league x JOIN public.league_players lp ON lp.id=x.player_id
      WHERE x.season_id=p_season_id AND lp.active=true
    UNION ALL
    SELECT lp.id,lp.display_name,'league_entry'::text
      FROM public.league_entries e JOIN public.league_players lp ON lp.id=e.player_id
      WHERE e.season_id=p_season_id AND e.active=true AND lp.active=true
        AND NOT EXISTS(SELECT 1 FROM public.self_signup_league x WHERE x.season_id=e.season_id AND x.player_id=e.player_id)
  ) q;
  RETURN jsonb_build_object('players',v_result);
END;
$function$;
REVOKE ALL ON FUNCTION public.admin_get_league_signup_players(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_league_signup_players(uuid) TO authenticated;

-- Maak app-accounts beschikbaar in het League-beheer. Dit maakt alleen een League-deelnemer
-- aan, nooit een club_players-record.
CREATE OR REPLACE FUNCTION public.admin_get_league_account_players()
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_result jsonb;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN RAISE EXCEPTION 'Geen beheerdersrechten.'; END IF;
  INSERT INTO public.league_players(profile_id,first_name,last_name,display_name,ado_player_id,active,updated_at)
  SELECT p.id,coalesce(p.first_name,''),coalesce(p.last_name,''),
         coalesce(nullif(trim(p.display_name),''),nullif(trim(concat_ws(' ',p.first_name,p.last_name)),''),'Speler'),
         p.ado_player_id,true,now()
  FROM public.profiles p
  ON CONFLICT(profile_id) WHERE profile_id IS NOT NULL DO UPDATE
    SET first_name=EXCLUDED.first_name,last_name=EXCLUDED.last_name,display_name=EXCLUDED.display_name,
        ado_player_id=EXCLUDED.ado_player_id,active=true,updated_at=now();
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'id',lp.id,'player_id',lp.id,'profile_id',lp.profile_id,'first_name',lp.first_name,
    'last_name',lp.last_name,'display_name',lp.display_name,'ado_player_id',lp.ado_player_id,
    'has_pin',EXISTS(SELECT 1 FROM public.player_pins pp WHERE pp.player_id=lp.id)
  ) ORDER BY lp.display_name,lp.id),'[]'::jsonb) INTO v_result
  FROM public.league_players lp WHERE lp.profile_id IS NOT NULL AND lp.active=true;
  RETURN jsonb_build_object('players',v_result);
END;
$function$;
REVOKE ALL ON FUNCTION public.admin_get_league_account_players() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_league_account_players() TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_get_league_management(p_season_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_divisions jsonb; v_entries jsonb; v_season jsonb;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN RAISE EXCEPTION 'Geen beheerdersrechten.'; END IF;
  SELECT to_jsonb(s) INTO v_season FROM public.competition_seasons s WHERE s.id=p_season_id AND s.competition='league';
  IF v_season IS NULL THEN RAISE EXCEPTION 'League-seizoen niet gevonden.'; END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object('id',d.id,'season_id',d.season_id,'name',d.name,
    'division_number',d.division_number,'max_players',d.max_players) ORDER BY d.division_number),'[]'::jsonb)
    INTO v_divisions FROM public.league_divisions d WHERE d.season_id=p_season_id;
  SELECT coalesce(jsonb_agg(jsonb_build_object('id',e.id,'season_id',e.season_id,'player_id',e.player_id,
    'display_name',lp.display_name,'profile_id',lp.profile_id,'avatar_url',p.avatar_url,
    'division_id',e.division_id,'active',e.active,'seed_position',e.seed_position,
    'points_adjustment',e.points_adjustment) ORDER BY d.division_number,e.seed_position NULLS LAST,lp.display_name),'[]'::jsonb)
    INTO v_entries FROM public.league_entries e JOIN public.league_players lp ON lp.id=e.player_id
    LEFT JOIN public.profiles p ON p.id=lp.profile_id LEFT JOIN public.league_divisions d ON d.id=e.division_id
    WHERE e.season_id=p_season_id;
  RETURN jsonb_build_object('season',v_season,'league_divisions',v_divisions,'league_entries',v_entries);
END;
$function$;
REVOKE ALL ON FUNCTION public.admin_get_league_management(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_league_management(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_my_matches(p_limit integer,p_offset integer)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $function$
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 100 OR p_offset IS NULL OR p_offset<0 THEN RAISE EXCEPTION 'Ongeldige paginering.'; END IF;
  RETURN (SELECT jsonb_build_object('matches',coalesce(jsonb_agg(q.data ORDER BY q.sort_date,q.id),'[]'::jsonb))
    FROM (SELECT m.id,coalesce(m.deadline_at,m.scheduled_at,m.created_at) sort_date,
      jsonb_build_object('match_id',m.id,'competition',m.competition,'season_id',m.season_id,'division_id',m.division_id,
      'player1_id',m.player1_id,'player2_id',m.player2_id,'player1_name',m.player1_name,'player2_name',m.player2_name,
      'player1_legs',m.player1_legs,'player2_legs',m.player2_legs,'status',m.status,'deadline_at',m.deadline_at,
      'scheduled_at',m.scheduled_at,'best_of',m.best_of,'starting_score',m.starting_score,'double_out',m.double_out,
      'winner_side',m.winner_side,'result_processed',m.result_processed) data
      FROM public.darts_matches m
      WHERE ((m.competition='league' AND EXISTS(SELECT 1 FROM public.league_players lp
                  WHERE lp.profile_id=auth.uid() AND lp.id IN(m.player1_id,m.player2_id)))
        OR (m.competition IN('ladder','challenge') AND public.current_club_player() IN(m.player1_id,m.player2_id)))
        AND m.competition IN('ladder','league','challenge') AND m.status NOT IN('completed','forfeit','cancelled')
        AND (m.season_id IS NULL OR EXISTS(SELECT 1 FROM public.competition_seasons s WHERE s.id=m.season_id AND s.status='active'))
      ORDER BY sort_date,m.id LIMIT p_limit OFFSET p_offset) q);
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_my_matches(integer,integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_get_my_matches(integer,integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_bookable_matches()
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_league_player uuid; v_club_player uuid; v_result jsonb;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  UPDATE public.club_match_reservation_requests SET status='cancelled',updated_at=now(),decided_at=now()
    WHERE status='pending' AND scheduled_at+make_interval(mins=>duration_minutes)<=now();
  SELECT id INTO v_league_player FROM public.league_players WHERE profile_id=auth.uid() AND active=true LIMIT 1;
  SELECT id INTO v_club_player FROM public.club_players WHERE profile_id=auth.uid() AND active=true LIMIT 1;
  SELECT coalesce(jsonb_agg(jsonb_build_object('id',m.id,'competition',m.competition,'season_id',m.season_id,
    'division_id',m.division_id,'player1_id',m.player1_id,'player2_id',m.player2_id,
    'player1_name',m.player1_name,'player2_name',m.player2_name,'scheduled_at',m.scheduled_at,
    'status',m.status,'starting_score',m.starting_score,'best_of',m.best_of,'double_out',m.double_out)
    ORDER BY m.scheduled_at NULLS LAST,m.created_at,m.id),'[]'::jsonb) INTO v_result
  FROM public.darts_matches m
  JOIN public.competition_settings cs ON cs.competition=m.competition AND cs.enabled=true
  LEFT JOIN public.competition_seasons s ON s.id=m.season_id
  LEFT JOIN public.challenges ch ON ch.id=m.challenge_id
  LEFT JOIN public.league_players lp1 ON lp1.id=m.player1_id AND m.competition='league'
  LEFT JOIN public.league_players lp2 ON lp2.id=m.player2_id AND m.competition='league'
  LEFT JOIN public.club_players cp1 ON cp1.id=m.player1_id AND m.competition='challenge'
  LEFT JOIN public.club_players cp2 ON cp2.id=m.player2_id AND m.competition='challenge'
  WHERE m.competition IN('league','challenge') AND m.status IN('scheduled','postponed')
    AND (m.competition<>'league' OR (s.status='active' AND lp1.active=true AND lp2.active=true))
    AND (m.competition<>'challenge' OR (cp1.active=true AND cp2.active=true AND ch.status='accepted'))
    AND m.board_id IS NULL
    AND ((m.competition='league' AND v_league_player IN(m.player1_id,m.player2_id))
      OR (m.competition='challenge' AND v_club_player IN(m.player1_id,m.player2_id)))
    AND NOT EXISTS(SELECT 1 FROM public.club_match_board_bookings b WHERE b.match_id=m.id)
    AND NOT EXISTS(SELECT 1 FROM public.club_match_reservation_requests q WHERE q.match_id=m.id AND q.status IN('pending','confirmed'));
  RETURN v_result;
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_bookable_matches() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_get_bookable_matches() TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_board_calendar(p_from date,p_to date)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $function$
DECLARE v_result jsonb; v_my_club uuid; v_my_league uuid;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  IF p_from IS NULL OR p_to IS NULL OR p_to<p_from OR p_to>p_from+90 THEN RAISE EXCEPTION 'Ongeldige kalenderperiode.'; END IF;
  SELECT id INTO v_my_club FROM public.club_players WHERE profile_id=auth.uid() AND active=true LIMIT 1;
  SELECT id INTO v_my_league FROM public.league_players WHERE profile_id=auth.uid() AND active=true LIMIT 1;
  SELECT jsonb_build_object(
    'my_player_id',coalesce(v_my_league,v_my_club),
    'reservations',coalesce((SELECT jsonb_agg(jsonb_build_object(
      'id',r.id,'match_id',r.match_id,'board_number',r.board_number,'player1_id',r.player1_id,'player2_id',r.player2_id,
      'player1_name',coalesce(lp1.display_name,cp1.display_name,concat_ws(' ',cp1.first_name,cp1.last_name)),
      'player2_name',coalesce(lp2.display_name,cp2.display_name,concat_ws(' ',cp2.first_name,cp2.last_name)),
      'competition',r.competition,'scheduled_at',r.scheduled_at,'duration_minutes',r.duration_minutes)
      ORDER BY r.scheduled_at,r.board_number)
      FROM public.club_match_board_bookings r
      LEFT JOIN public.league_players lp1 ON lp1.id=r.player1_id AND r.competition='league'
      LEFT JOIN public.league_players lp2 ON lp2.id=r.player2_id AND r.competition='league'
      LEFT JOIN public.club_players cp1 ON cp1.id=r.player1_id AND r.competition='challenge'
      LEFT JOIN public.club_players cp2 ON cp2.id=r.player2_id AND r.competition='challenge'
      WHERE r.scheduled_at<(((p_to+1)::timestamp) AT TIME ZONE 'Europe/Brussels')
        AND r.scheduled_at+make_interval(mins=>r.duration_minutes)>(p_from::timestamp AT TIME ZONE 'Europe/Brussels')),'[]'::jsonb),
    'pending_reservations',coalesce((SELECT jsonb_agg(jsonb_build_object(
      'id',q.id,'match_id',q.match_id,'board_number',q.board_number,'player1_id',q.player1_id,'player2_id',q.player2_id,
      'player1_name',coalesce(lp1.display_name,cp1.display_name,concat_ws(' ',cp1.first_name,cp1.last_name)),
      'player2_name',coalesce(lp2.display_name,cp2.display_name,concat_ws(' ',cp2.first_name,cp2.last_name)),
      'proposer_player_id',q.proposer_player_id,'opponent_player_id',q.opponent_player_id,
      'proposer_name',coalesce(lpp.display_name,cpp.display_name,concat_ws(' ',cpp.first_name,cpp.last_name)),
      'opponent_name',coalesce(lpo.display_name,cpo.display_name,concat_ws(' ',cpo.first_name,cpo.last_name)),
      'competition',q.competition,'scheduled_at',q.scheduled_at,'duration_minutes',q.duration_minutes,
      'status',q.status,'created_at',q.created_at,
      'can_respond',CASE WHEN q.competition='league' THEN v_my_league=q.opponent_player_id ELSE v_my_club=q.opponent_player_id END,
      'can_cancel',q.created_by=auth.uid()) ORDER BY q.scheduled_at)
      FROM public.club_match_reservation_requests q
      LEFT JOIN public.league_players lp1 ON lp1.id=q.player1_id AND q.competition='league'
      LEFT JOIN public.league_players lp2 ON lp2.id=q.player2_id AND q.competition='league'
      LEFT JOIN public.club_players cp1 ON cp1.id=q.player1_id AND q.competition='challenge'
      LEFT JOIN public.club_players cp2 ON cp2.id=q.player2_id AND q.competition='challenge'
      LEFT JOIN public.league_players lpp ON lpp.id=q.proposer_player_id AND q.competition='league'
      LEFT JOIN public.league_players lpo ON lpo.id=q.opponent_player_id AND q.competition='league'
      LEFT JOIN public.club_players cpp ON cpp.id=q.proposer_player_id AND q.competition='challenge'
      LEFT JOIN public.club_players cpo ON cpo.id=q.opponent_player_id AND q.competition='challenge'
      WHERE q.status='pending' AND q.scheduled_at+make_interval(mins=>q.duration_minutes)>now()
        AND ((q.competition='league' AND v_my_league IN(q.player1_id,q.player2_id))
          OR (q.competition='challenge' AND v_my_club IN(q.player1_id,q.player2_id)))
        AND q.scheduled_at<(((p_to+1)::timestamp) AT TIME ZONE 'Europe/Brussels')
        AND q.scheduled_at+make_interval(mins=>q.duration_minutes)>(p_from::timestamp AT TIME ZONE 'Europe/Brussels')),'[]'::jsonb),
    'blackouts',coalesce((SELECT jsonb_agg(jsonb_build_object('id',b.id,'match_date',b.match_date,'club_name',b.club_name,
      'opponent_name',b.opponent_name,'division',b.division) ORDER BY b.match_date,b.club_name)
      FROM public.board_blackouts b WHERE b.match_date BETWEEN p_from-1 AND p_to),'[]'::jsonb)
  ) INTO v_result;
  RETURN v_result;
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_board_calendar(date,date) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_get_board_calendar(date,date) TO authenticated;

CREATE OR REPLACE FUNCTION public.create_board_reservation(p_board_number smallint, p_match_id uuid, p_scheduled_at timestamp with time zone, p_duration_minutes integer DEFAULT 90)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_mine uuid;
  v_opponent uuid;
  v_opponent_has_account boolean;
  v_opponent_profile uuid;
  v_board_id uuid;
  v_finish_at timestamptz;
  v_local_date date;
  v_local_start time;
  v_latest_finish timestamptz;
  v_game public.darts_matches%ROWTYPE;
  v_created public.club_match_reservation_requests%ROWTYPE;
  v_lock bigint;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  IF p_board_number IS NULL OR p_board_number NOT IN (1, 2) THEN RAISE EXCEPTION 'Ongeldig dartbord.'; END IF;
  SELECT d.id INTO v_board_id
  FROM public.dartboards d
  WHERE d.board_number = p_board_number AND d.active = true
  LIMIT 1;
  IF v_board_id IS NULL THEN RAISE EXCEPTION 'Dit dartbord is niet actief.'; END IF;
  IF p_duration_minutes IS NULL OR p_duration_minutes NOT IN (30, 60, 90, 120, 150, 180) THEN
    RAISE EXCEPTION 'Ongeldige speelduur.';
  END IF;
  IF p_scheduled_at IS NULL OR p_scheduled_at <= now() THEN
    RAISE EXCEPTION 'Kies een tijdstip in de toekomst.';
  END IF;

  -- Synchroniseer met de bestaande tablet-reserverings-RPC's. Die gebruiken
  -- dezelfde lock vóór ze een match aan een live dartbord koppelen.
  PERFORM pg_advisory_xact_lock(827364293::bigint);

  UPDATE public.club_match_reservation_requests
  SET status = 'cancelled', updated_at = now(), decided_at = now()
  WHERE match_id = p_match_id AND status = 'pending'
    AND scheduled_at + make_interval(mins => duration_minutes) <= now();

  SELECT * INTO v_game
  FROM public.darts_matches m
  WHERE m.id = p_match_id
  FOR UPDATE;
  IF NOT FOUND OR v_game.competition NOT IN ('league', 'challenge')
     OR v_game.status NOT IN ('scheduled', 'postponed') OR v_game.board_id IS NOT NULL THEN
    RAISE EXCEPTION 'Deze League- of Challengewedstrijd kan niet worden ingepland.';
  END IF;
  IF v_game.competition='league' THEN
    SELECT lp.id INTO v_mine FROM public.league_players lp WHERE lp.profile_id=auth.uid() AND lp.active=true LIMIT 1;
  ELSE
    SELECT cp.id INTO v_mine FROM public.club_players cp WHERE cp.profile_id=auth.uid() AND cp.active=true LIMIT 1;
  END IF;
  IF v_mine IS NULL THEN RAISE EXCEPTION 'Je account is niet ingeschreven als deelnemer van deze competitie.'; END IF;
  IF v_mine NOT IN (v_game.player1_id, v_game.player2_id) THEN
    RAISE EXCEPTION 'Je bent geen speler in deze wedstrijd.';
  END IF;

  v_opponent := CASE WHEN v_game.player1_id = v_mine THEN v_game.player2_id ELSE v_game.player1_id END;
  IF v_game.competition='league' THEN
    SELECT (lp.active AND lp.profile_id IS NOT NULL), lp.profile_id INTO v_opponent_has_account, v_opponent_profile
    FROM public.league_players lp WHERE lp.id=v_opponent;
  ELSE
    SELECT (cp.active AND cp.profile_id IS NOT NULL), cp.profile_id INTO v_opponent_has_account, v_opponent_profile
    FROM public.club_players cp WHERE cp.id=v_opponent;
  END IF;
  IF coalesce(v_opponent_has_account,false)=false THEN
    RAISE EXCEPTION 'Je tegenstander heeft nog geen actief app-account.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.competition_settings cs
    WHERE cs.competition = v_game.competition AND cs.enabled = true
  ) THEN
    RAISE EXCEPTION 'Deze competitie is momenteel uitgeschakeld.';
  END IF;
  IF v_game.competition = 'challenge' AND NOT EXISTS (
    SELECT 1 FROM public.challenges c
    WHERE c.id = v_game.challenge_id AND c.status = 'accepted'
  ) THEN
    RAISE EXCEPTION 'Deze Challenge is nog niet aanvaard.';
  END IF;

  v_finish_at := p_scheduled_at + make_interval(mins => p_duration_minutes);
  v_local_date := (p_scheduled_at AT TIME ZONE 'Europe/Brussels')::date;
  v_local_start := (p_scheduled_at AT TIME ZONE 'Europe/Brussels')::time;
  v_latest_finish := CASE
    WHEN v_local_start < time '01:00'
      THEN (v_local_date::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels'
    ELSE ((v_local_date + 1)::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels'
  END;

  FOR v_lock IN
    SELECT lock_key FROM (VALUES
      (hashtextextended('board:' || p_board_number::text, 0)),
      (hashtextextended('player:' || v_game.player1_id::text, 0)),
      (hashtextextended('player:' || v_game.player2_id::text, 0)),
      (hashtextextended('match:' || p_match_id::text, 0))
    ) AS locks(lock_key)
    ORDER BY lock_key
  LOOP
    PERFORM pg_advisory_xact_lock(v_lock);
  END LOOP;

  IF (v_local_start >= time '01:00' AND v_local_start < time '08:00')
     OR v_local_start > time '23:00' OR v_finish_at > v_latest_finish THEN
    RAISE EXCEPTION 'Kies een startuur tussen 08:00 en 23:00 of 00:00 en eindig uiterlijk om 01:00.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.board_blackouts b
    WHERE tstzrange(
      (b.match_date::timestamp + time '20:00') AT TIME ZONE 'Europe/Brussels',
      ((b.match_date + 1)::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels', '[)'
    ) && tstzrange(p_scheduled_at, v_finish_at, '[)')
  ) THEN
    RAISE EXCEPTION 'Beide dartborden zijn op dit tijdstip geblokkeerd voor een thuismatch.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.club_match_board_bookings b
    WHERE (b.board_number = p_board_number
       OR b.player1_id IN (v_game.player1_id, v_game.player2_id)
       OR b.player2_id IN (v_game.player1_id, v_game.player2_id))
      AND tstzrange(b.scheduled_at, b.scheduled_at + make_interval(mins => b.duration_minutes), '[)')
          && tstzrange(p_scheduled_at, v_finish_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.club_match_reservation_requests q
    WHERE q.status = 'pending'
      AND (q.board_number = p_board_number
        OR q.player1_id IN (v_game.player1_id, v_game.player2_id)
        OR q.player2_id IN (v_game.player1_id, v_game.player2_id))
      AND tstzrange(q.scheduled_at, q.scheduled_at + make_interval(mins => q.duration_minutes), '[)')
          && tstzrange(p_scheduled_at, v_finish_at, '[)')
  ) THEN
    RAISE EXCEPTION 'Dit bord of één van de spelers is op dat tijdstip al gereserveerd of voorgesteld.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.darts_matches busy
    WHERE busy.id <> v_game.id
      AND busy.status IN ('awaiting_start_confirmation', 'in_progress', 'paused', 'awaiting_result_confirmation')
      AND (busy.board_id = v_board_id
        OR busy.player1_id IN (v_game.player1_id, v_game.player2_id)
        OR busy.player2_id IN (v_game.player1_id, v_game.player2_id))
  ) THEN
    RAISE EXCEPTION 'Eén van de spelers of dit dartbord is momenteel in gebruik op een tablet.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.club_match_board_bookings b WHERE b.match_id = p_match_id
  ) OR EXISTS (
    SELECT 1 FROM public.club_match_reservation_requests q
    WHERE q.match_id = p_match_id AND q.status IN ('pending', 'confirmed')
  ) THEN
    RAISE EXCEPTION 'Voor deze wedstrijd bestaat al een reservatie of een openstaand voorstel.';
  END IF;

  INSERT INTO public.club_match_reservation_requests (
    match_id, board_number, player1_id, player2_id,
    proposer_player_id, opponent_player_id, competition,
    scheduled_at, duration_minutes, created_by, proposer_approved_at, status
  ) VALUES (
    p_match_id, p_board_number, v_game.player1_id, v_game.player2_id,
    v_mine, v_opponent, v_game.competition,
    p_scheduled_at, p_duration_minutes, auth.uid(), now(), 'pending'
  ) RETURNING * INTO v_created;

  IF to_regprocedure('public.v7_queue_push(uuid[],text,text,text)') IS NOT NULL AND v_opponent_profile IS NOT NULL THEN
    BEGIN
      EXECUTE 'SELECT public.v7_queue_push($1, $2, $3, $4)'
        USING ARRAY[CASE WHEN v_game.competition='league' THEN v_opponent_profile ELSE v_opponent END]::uuid[],
              'Voorstel voor wedstrijdreservatie',
              'Je tegenstander stelt een datum, uur en dartbord voor. Bevestig of weiger in de kalender.', '#boards';
    EXCEPTION WHEN OTHERS THEN NULL; END;
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'request_id', v_created.id,
    'status', v_created.status,
    'message', 'Voorstel verstuurd. De reservatie wordt pas definitief na goedkeuring door je tegenstander.'
  );
END;
$function$;


CREATE OR REPLACE FUNCTION public.respond_board_reservation_request(p_request_id uuid, p_accept boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_mine uuid;
  v_request public.club_match_reservation_requests%ROWTYPE;
  v_game public.darts_matches%ROWTYPE;
  v_board_id uuid;
  v_finish_at timestamptz;
  v_lock bigint;
  v_proposer_profile uuid;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  IF p_accept IS NULL THEN RAISE EXCEPTION 'Kies goedkeuren of weigeren.'; END IF;

  -- Zelfde globale transactievergrendeling als de tablet-startfunctie.
  PERFORM pg_advisory_xact_lock(827364293::bigint);

  SELECT * INTO v_request
  FROM public.club_match_reservation_requests q
  WHERE q.id = p_request_id
  FOR UPDATE;
  IF NOT FOUND OR v_request.status <> 'pending' THEN
    RAISE EXCEPTION 'Dit voorstel is niet meer beschikbaar.';
  END IF;
  IF v_request.competition='league' THEN
    SELECT id INTO v_mine FROM public.league_players WHERE profile_id=auth.uid() AND active=true LIMIT 1;
  ELSE
    SELECT id INTO v_mine FROM public.club_players WHERE profile_id=auth.uid() AND active=true LIMIT 1;
  END IF;
  IF v_mine IS NULL THEN RAISE EXCEPTION 'Je account is geen actieve deelnemer van deze wedstrijd.'; END IF;
  IF v_mine <> v_request.opponent_player_id THEN
    RAISE EXCEPTION 'Alleen de uitgenodigde tegenstander kan dit voorstel beantwoorden.';
  END IF;

  -- Weigeren blijft mogelijk, ook wanneer de onderliggende match intussen
  -- administratief werd geannuleerd of afgesloten.
  IF NOT p_accept THEN
    UPDATE public.club_match_reservation_requests
    SET status = 'declined', responded_by = auth.uid(), updated_at = now(), decided_at = now()
    WHERE id = v_request.id;

    IF v_request.competition='challenge' AND to_regprocedure('public.v7_queue_push(uuid[],text,text,text)') IS NOT NULL THEN
      EXECUTE 'SELECT public.v7_queue_push($1, $2, $3, $4)'
        USING ARRAY[v_request.proposer_player_id]::uuid[], 'Wedstrijdreservatie geweigerd',
              'Je tegenstander kan niet op het voorgestelde moment. Stel een nieuw moment voor.', '#boards';
    END IF;

    RETURN jsonb_build_object('success', true, 'status', 'declined', 'message', 'Voorstel geweigerd. De kalenderboeking is niet aangemaakt.');
  END IF;

  SELECT * INTO v_game
  FROM public.darts_matches m
  WHERE m.id = v_request.match_id
  FOR UPDATE;
  IF NOT FOUND OR v_game.status NOT IN ('scheduled', 'postponed') OR v_game.board_id IS NOT NULL THEN
    RAISE EXCEPTION 'Deze wedstrijd is intussen niet meer planbaar.';
  END IF;
  IF v_game.competition <> v_request.competition
     OR v_game.player1_id <> v_request.player1_id
     OR v_game.player2_id <> v_request.player2_id THEN
    RAISE EXCEPTION 'De wedstrijdgegevens zijn gewijzigd. Vraag een nieuw voorstel aan.';
  END IF;
  IF v_request.competition='league' THEN
    IF NOT EXISTS (SELECT 1 FROM public.league_players lp WHERE lp.id=v_request.proposer_player_id AND lp.active=true AND lp.profile_id=v_request.created_by)
       OR NOT EXISTS (SELECT 1 FROM public.league_players lp WHERE lp.id=v_request.opponent_player_id AND lp.active=true AND lp.profile_id=auth.uid()) THEN
      RAISE EXCEPTION 'Eén van de League-deelnemers is niet langer aan een app-account gekoppeld.';
    END IF;
    SELECT profile_id INTO v_proposer_profile FROM public.league_players WHERE id=v_request.proposer_player_id;
  ELSE
    IF NOT EXISTS (SELECT 1 FROM public.club_players cp WHERE cp.id=v_request.proposer_player_id AND cp.active=true AND cp.profile_id=v_request.created_by)
       OR NOT EXISTS (SELECT 1 FROM public.club_players cp WHERE cp.id=v_request.opponent_player_id AND cp.active=true AND cp.profile_id=auth.uid()) THEN
      RAISE EXCEPTION 'Eén van de Challenge-spelers is niet langer aan een app-account gekoppeld.';
    END IF;
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.club_match_board_bookings b
    WHERE b.match_id = v_request.match_id
  ) THEN
    RAISE EXCEPTION 'Voor deze wedstrijd bestaat intussen al een definitieve kalenderboeking.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.competition_settings cs
    WHERE cs.competition = v_game.competition AND cs.enabled = true
  ) THEN
    RAISE EXCEPTION 'Deze competitie is intussen uitgeschakeld.';
  END IF;
  IF v_game.competition = 'challenge' AND NOT EXISTS (
    SELECT 1 FROM public.challenges c
    WHERE c.id = v_game.challenge_id AND c.status = 'accepted'
  ) THEN
    RAISE EXCEPTION 'Deze Challenge is intussen niet meer aanvaard.';
  END IF;

  FOR v_lock IN
    SELECT lock_key FROM (VALUES
      (hashtextextended('board:' || v_request.board_number::text, 0)),
      (hashtextextended('player:' || v_request.player1_id::text, 0)),
      (hashtextextended('player:' || v_request.player2_id::text, 0)),
      (hashtextextended('match:' || v_request.match_id::text, 0))
    ) AS locks(lock_key)
    ORDER BY lock_key
  LOOP
    PERFORM pg_advisory_xact_lock(v_lock);
  END LOOP;

  IF v_request.scheduled_at + make_interval(mins => v_request.duration_minutes) <= now() THEN
    UPDATE public.club_match_reservation_requests
    SET status = 'cancelled', updated_at = now(), decided_at = now()
    WHERE id = v_request.id;
    RETURN jsonb_build_object('success', true, 'status', 'expired', 'message', 'Dit voorstel is intussen verlopen. Vraag een nieuw moment aan.');
  END IF;
  IF v_request.scheduled_at <= now() THEN
    RAISE EXCEPTION 'Het voorgestelde startuur is intussen verstreken. Vraag een nieuw moment aan.';
  END IF;
  SELECT d.id INTO v_board_id
  FROM public.dartboards d
  WHERE d.board_number = v_request.board_number AND d.active = true
  LIMIT 1;
  IF v_board_id IS NULL THEN RAISE EXCEPTION 'Het voorgestelde dartbord is niet meer actief.'; END IF;

  v_finish_at := v_request.scheduled_at + make_interval(mins => v_request.duration_minutes);

  IF EXISTS (
    SELECT 1 FROM public.darts_matches busy
    WHERE busy.id <> v_game.id
      AND busy.status IN ('awaiting_start_confirmation', 'in_progress', 'paused', 'awaiting_result_confirmation')
      AND (busy.board_id = v_board_id
        OR busy.player1_id IN (v_request.player1_id, v_request.player2_id)
        OR busy.player2_id IN (v_request.player1_id, v_request.player2_id))
  ) THEN
    RAISE EXCEPTION 'Eén van de spelers of dit dartbord is intussen in gebruik op een tablet.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.board_blackouts b
    WHERE tstzrange(
      (b.match_date::timestamp + time '20:00') AT TIME ZONE 'Europe/Brussels',
      ((b.match_date + 1)::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels', '[)'
    ) && tstzrange(v_request.scheduled_at, v_finish_at, '[)')
  ) THEN
    RAISE EXCEPTION 'Dit tijdstip valt intussen samen met een ADO-thuismatch.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.club_match_board_bookings b
    WHERE (b.board_number = v_request.board_number
       OR b.player1_id IN (v_request.player1_id, v_request.player2_id)
       OR b.player2_id IN (v_request.player1_id, v_request.player2_id))
      AND b.match_id <> v_request.match_id
      AND tstzrange(b.scheduled_at, b.scheduled_at + make_interval(mins => b.duration_minutes), '[)')
          && tstzrange(v_request.scheduled_at, v_finish_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.club_match_reservation_requests q
    WHERE q.status = 'pending' AND q.id <> v_request.id
      AND (q.board_number = v_request.board_number
        OR q.player1_id IN (v_request.player1_id, v_request.player2_id)
        OR q.player2_id IN (v_request.player1_id, v_request.player2_id))
      AND tstzrange(q.scheduled_at, q.scheduled_at + make_interval(mins => q.duration_minutes), '[)')
          && tstzrange(v_request.scheduled_at, v_finish_at, '[)')
  ) THEN
    RAISE EXCEPTION 'Het bord of één van de spelers is intussen op dat tijdstip ingepland. Vraag een nieuw moment aan.';
  END IF;

  INSERT INTO public.club_match_board_bookings (
    board_number, match_id, player1_id, player2_id, competition,
    scheduled_at, duration_minutes, created_by
  ) VALUES (
    v_request.board_number, v_request.match_id, v_request.player1_id, v_request.player2_id,
    v_request.competition, v_request.scheduled_at, v_request.duration_minutes, v_request.created_by
  );

  -- De geplande reservatie mag de wedstrijd niet aan een live bord koppelen.
  -- board_id blijft NULL zodat de bestaande tablet-reserveringsflow intact blijft.
  UPDATE public.darts_matches
  SET scheduled_at = v_request.scheduled_at,
      updated_at = now(),
      revision = revision + 1
  WHERE id = v_request.match_id;

  UPDATE public.club_match_reservation_requests
  SET status = 'confirmed', opponent_approved_at = now(), responded_by = auth.uid(),
      updated_at = now(), decided_at = now()
  WHERE id = v_request.id;

  IF v_request.competition='challenge' AND to_regprocedure('public.v7_queue_push(uuid[],text,text,text)') IS NOT NULL THEN
    EXECUTE 'SELECT public.v7_queue_push($1, $2, $3, $4)'
      USING ARRAY[v_request.proposer_player_id]::uuid[], 'Wedstrijdreservatie goedgekeurd',
            'Beide spelers hebben de datum, het uur en het dartbord bevestigd. De reservatie staat in de kalender.', '#boards';
  END IF;

  RETURN jsonb_build_object('success', true, 'status', 'confirmed', 'message', 'Goedgekeurd. De reservatie staat nu definitief in de kalender.');
END;
$function$;


CREATE OR REPLACE FUNCTION public.get_board_matches(p_device_token text, p_competition text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_device_id uuid;
    v_board_id uuid;
    v_today date :=
        (now() AT TIME ZONE 'Europe/Brussels')::date;

    v_matches jsonb;

BEGIN

    -- Geregistreerde tablet controleren

    v_device_id :=
        public.verify_board_device(
            p_device_token
        );

    SELECT board_id
    INTO v_board_id
    FROM public.dartboard_devices
    WHERE id = v_device_id
    AND active = true
    AND revoked_at IS NULL;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Deze tablet is niet geregistreerd.';
    END IF;

    -- Competitiefilter controleren

    IF p_competition IS NOT NULL
       AND p_competition NOT IN (
           'ladder',
           'league',
           'challenge'
       )
    THEN
        RAISE EXCEPTION
            'Ongeldige competitie.';
    END IF;

    -- Beschikbare wedstrijden ophalen

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'match_id', m.id,
                'competition', m.competition,
                'competition_name', cs.display_name,

                'season_id', m.season_id,
                'season_name', s.name,

                'division_id', m.division_id,
                'division_name', ld.name,

                'round_number',
                    COALESCE(
                        lr.round_number,
                        lgr.round_number
                    ),

                'player1_id', m.player1_id,
                'player1_name', m.player1_name,
                'player1_avatar', p1.avatar_url,

                'player2_id', m.player2_id,
                'player2_name', m.player2_name,
                'player2_avatar', p2.avatar_url,

                'starting_score', m.starting_score,
                'best_of', m.best_of,
                'first_to', (m.best_of + 1) / 2,
                'double_out', m.double_out,

                'status', m.status,
                'scheduled_at', m.scheduled_at,
                'deadline_at', m.deadline_at,

                'requires_confirmation',
                    m.requires_confirmation,

                'ladder_position1', le1.position,
                'ladder_position2', le2.position
            )

            ORDER BY
                (m.status = 'postponed') DESC,
                m.deadline_at ASC NULLS LAST,
                m.scheduled_at ASC NULLS LAST,
                m.created_at ASC

        ),
        '[]'::jsonb
    )

    INTO v_matches

    FROM public.darts_matches m

    JOIN public.competition_settings cs
        ON cs.competition = m.competition

    LEFT JOIN public.club_players cp1
        ON cp1.id = m.player1_id AND m.competition <> 'league'

    LEFT JOIN public.club_players cp2
        ON cp2.id = m.player2_id AND m.competition <> 'league'

    LEFT JOIN public.league_players lp1
        ON lp1.id = m.player1_id AND m.competition = 'league'

    LEFT JOIN public.league_players lp2
        ON lp2.id = m.player2_id AND m.competition = 'league'

    LEFT JOIN public.profiles p1
        ON p1.id = COALESCE(cp1.profile_id, lp1.profile_id)

    LEFT JOIN public.profiles p2
        ON p2.id = COALESCE(cp2.profile_id, lp2.profile_id)

    LEFT JOIN public.competition_seasons s
        ON s.id = m.season_id

    LEFT JOIN public.league_divisions ld
        ON ld.id = m.division_id

    LEFT JOIN public.ladder_rounds lr
        ON lr.id = m.ladder_round_id

    LEFT JOIN public.league_rounds lgr
        ON lgr.id = m.league_round_id

    LEFT JOIN public.challenges ch
        ON ch.id = m.challenge_id

    LEFT JOIN public.ladder_entries le1
        ON le1.season_id = m.season_id
        AND le1.player_id = m.player1_id
        AND m.competition = 'ladder'

    LEFT JOIN public.ladder_entries le2
        ON le2.season_id = m.season_id
        AND le2.player_id = m.player2_id
        AND m.competition = 'ladder'

    WHERE m.status IN (
        'scheduled',
        'postponed'
    )

    AND m.competition IN (
        'ladder',
        'league',
        'challenge'
    )

    AND cs.enabled = true
    AND ((m.competition = 'league' AND lp1.active = true AND lp2.active = true)
      OR (m.competition <> 'league' AND cp1.active = true AND cp2.active = true))

    AND (
        p_competition IS NULL
        OR m.competition = p_competition
    )

    -- Wedstrijd moet vrij zijn

    AND m.board_id IS NULL

    -- Competitiespecifieke voorwaarden

    AND (

        (
            m.competition = 'challenge'
            AND ch.status = 'accepted'
        )

        OR

        (
            m.competition = 'ladder'
            AND s.status = 'active'
            AND lr.start_date <= v_today
        )

        OR

        (
            m.competition = 'league'
            AND s.status = 'active'
            AND lgr.start_date <= v_today
        )

    )

    -- Spelers mogen niet gelijktijdig
    -- een andere wedstrijd spelen

    AND NOT EXISTS (

        SELECT 1

        FROM public.darts_matches busy

        WHERE busy.id <> m.id

        AND busy.status IN (
            'awaiting_start_confirmation',
            'in_progress',
            'paused',
            'awaiting_result_confirmation'
        )

        AND (
            busy.player1_id IN (
                m.player1_id,
                m.player2_id
            )
            OR
            busy.player2_id IN (
                m.player1_id,
                m.player2_id
            )
        )

    );

    RETURN jsonb_build_object(
        'success', true,
        'board_id', v_board_id,
        'match_count', jsonb_array_length(v_matches),
        'matches', v_matches
    );

END;
$function$;


CREATE OR REPLACE FUNCTION public.verify_player_pin(p_player_id uuid, p_pin text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_pin public.player_pins%ROWTYPE;
    v_attempts integer;
    v_locked_until timestamptz;
BEGIN
    -- Actieve speler controleren

    IF NOT EXISTS (SELECT 1 FROM public.club_players WHERE id=p_player_id AND active=true)
       AND NOT EXISTS (SELECT 1 FROM public.league_players WHERE id=p_player_id AND active=true) THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'PLAYER_UNAVAILABLE',
            'message', 'Speler niet beschikbaar.'
        );
    END IF;

    -- PIN-record vergrendelen tijdens controle

    SELECT *
    INTO v_pin
    FROM public.player_pins
    WHERE player_id = p_player_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'PIN_NOT_SET',
            'message', 'Er is nog geen pincode ingesteld.'
        );
    END IF;

    -- Tijdelijke blokkering controleren

    IF v_pin.locked_until IS NOT NULL
       AND v_pin.locked_until > now()
    THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'PIN_LOCKED',
            'message', 'Pincode tijdelijk geblokkeerd.',
            'locked_until', v_pin.locked_until,
            'remaining_seconds',
            GREATEST(
                0,
                CEIL(
                    EXTRACT(
                        EPOCH FROM
                        (v_pin.locked_until - now())
                    )
                )::integer
            )
        );
    END IF;

    -- Teller herstellen na verlopen blokkering

    IF v_pin.locked_until IS NOT NULL
       AND v_pin.locked_until <= now()
    THEN
        UPDATE public.player_pins
        SET failed_attempts = 0,
            locked_until = NULL
        WHERE player_id = p_player_id;

        v_pin.failed_attempts := 0;
    END IF;

    -- Pincode controleren

    IF p_pin IS NOT NULL
       AND p_pin ~ '^[0-9]{4}$'
       AND extensions.crypt(
           p_pin,
           v_pin.pin_hash
       ) = v_pin.pin_hash
    THEN
        UPDATE public.player_pins
        SET failed_attempts = 0,
            locked_until = NULL,
            last_verified_at = now()
        WHERE player_id = p_player_id;

        RETURN jsonb_build_object(
            'success', true,
            'code', 'PIN_VERIFIED',
            'player_id', p_player_id,
            'pin_version', v_pin.pin_version,
            'must_change_pin', v_pin.must_change_pin
        );
    END IF;

    -- Foutieve poging registreren

    v_attempts := v_pin.failed_attempts + 1;

    IF v_attempts >= 5 THEN

        v_locked_until := now() + interval '5 minutes';

        UPDATE public.player_pins
        SET failed_attempts = v_attempts,
            locked_until = v_locked_until
        WHERE player_id = p_player_id;

        RETURN jsonb_build_object(
            'success', false,
            'code', 'PIN_LOCKED',
            'message',
            'Te veel foutieve pogingen. Probeer over vijf minuten opnieuw.',
            'locked_until', v_locked_until,
            'remaining_seconds', 300
        );

    ELSE

        UPDATE public.player_pins
        SET failed_attempts = v_attempts
        WHERE player_id = p_player_id;

        RETURN jsonb_build_object(
            'success', false,
            'code', 'INVALID_PIN',
            'message', 'Onjuiste pincode.',
            'attempts_remaining', 5 - v_attempts
        );

    END IF;
END;
$function$;


REVOKE ALL ON FUNCTION public.app_get_league_signup_overview() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.app_get_league_signup_overview() TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_get_league_signup_players(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_get_league_account_players() TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_get_league_management(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_save_league_entry(uuid,uuid,uuid,boolean,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_batch_enroll_players(uuid,uuid[],uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_remove_league_signup_player(uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_get_league_payment_data(uuid,uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_set_league_payment(uuid,uuid,boolean,date,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_bookable_matches() TO authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_board_calendar(date,date) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_board_reservation(smallint,uuid,timestamptz,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.respond_board_reservation_request(uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_board_matches(text,text) TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.verify_player_pin(uuid,text) TO service_role;

-- Bij het verwijderen van een clubspelersprofiel blijft de afzonderlijke League-identiteit bestaan.
-- Bewaar daarom de gedeelde PIN-hash en League-historiek wanneer dezelfde UUID in league_players staat.
CREATE OR REPLACE FUNCTION public.admin_delete_club_player(p_player_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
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

  SELECT EXISTS(
    SELECT 1 FROM public.league_players lp WHERE lp.id=p_player_id
  ) INTO v_keep_league;

  IF NOT v_keep_league THEN
    DELETE FROM public.self_signup_league WHERE player_id=p_player_id;
    DELETE FROM public.player_pins WHERE player_id=p_player_id;
  END IF;

  -- Keep the audit trail without depending on the club player record.
  UPDATE public.darts_admin_audit
  SET player_id=NULL, details=coalesce(details,'{}'::jsonb) || jsonb_build_object('deleted_player_id',p_player_id)
  WHERE player_id=p_player_id;

  BEGIN
    DELETE FROM public.club_players WHERE id=p_player_id;
  EXCEPTION WHEN foreign_key_violation THEN
    UPDATE public.club_players SET active=false,profile_id=NULL,ado_player_id=NULL,
      first_name='Verwijderde',last_name='speler',display_name=replacement,
      updated_at=now(),deleted_at=now()
    WHERE id=p_player_id;

    UPDATE public.ladder_entries SET active=false WHERE player_id=p_player_id;
    IF NOT v_keep_league THEN
      UPDATE public.league_entries SET active=false WHERE player_id=p_player_id;
    END IF;

    -- League-wedstrijden blijven aan league_players gekoppeld; alleen andere
    -- clubcompetities worden geannuleerd bij het verwijderen van het clubprofiel.
    WITH cancelled AS (
      UPDATE public.darts_matches SET
        status='cancelled',board_id=NULL,device_id=NULL,revision=revision+1,updated_at=now()
      WHERE p_player_id IN (player1_id,player2_id) AND competition<>'league' AND NOT result_processed
        AND status IN ('scheduled','postponed','awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation')
      RETURNING id
    )
    SELECT array_agg(id) INTO cancelled_ids FROM cancelled;
    UPDATE public.darts_legs SET status='cancelled'
      WHERE match_id=ANY(cancelled_ids) AND status='in_progress';
    UPDATE public.match_confirmations SET invalidated_at=now()
      WHERE match_id=ANY(cancelled_ids) AND invalidated_at IS NULL;
    UPDATE public.challenges SET status='cancelled',updated_at=now()
      WHERE p_player_id IN (challenger_id,opponent_id) AND status IN ('pending','accepted','in_progress')
        AND NOT EXISTS (SELECT 1 FROM public.darts_matches m WHERE m.challenge_id=challenges.id AND m.status='disputed');

    UPDATE public.darts_matches SET
      player1_name=CASE WHEN player1_id=p_player_id THEN replacement ELSE player1_name END,
      player2_name=CASE WHEN player2_id=p_player_id THEN replacement ELSE player2_name END
    WHERE p_player_id IN (player1_id,player2_id) AND competition<>'league';
  END;

  INSERT INTO public.darts_admin_audit(admin_id,action,details)
  VALUES (auth.uid(),'club_player_deleted',jsonb_build_object(
    'deleted_player_id',p_player_id,
    'league_identity_preserved',v_keep_league,
    'league_pin_preserved',v_keep_league,
    'cancelled_matches',coalesce(cardinality(cancelled_ids),0)
  ));
  RETURN jsonb_build_object('success',true,'league_identity_preserved',v_keep_league,
    'league_pin_preserved',v_keep_league,'cancelled_matches',coalesce(cardinality(cancelled_ids),0));
END;
$function$;

COMMIT;
NOTIFY pgrst, 'reload schema';

NOTIFY pgrst, 'reload schema';
