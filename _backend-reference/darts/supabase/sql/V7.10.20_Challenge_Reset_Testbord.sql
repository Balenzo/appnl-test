-- Bal Enzo Darts V7.10.20
-- 1) Afzonderlijk testscorebord 3 voor laptopgebruik.
-- 2) Veilige reset uitsluitend voor actieve Challenge Matches vanaf het gekoppelde bord.
-- 3) Nieuwe Challenge-reservatie waarbij Speler 1 en Speler 2 expliciet worden gekozen.

BEGIN;

-- Het derde bord is uitsluitend een testbord en wordt niet toegevoegd aan de
-- kalender-/reservatiefuncties. De kalender blijft bewust Bord 1 en Bord 2 gebruiken.
DO $block$
DECLARE
  c record;
BEGIN
  FOR c IN
    SELECT conname, pg_get_constraintdef(oid) AS definition
    FROM pg_constraint
    WHERE conrelid = 'public.dartboards'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%board_number%'
  LOOP
    -- Verwijder alleen een bestaande CHECK die de reeks 1-2 hard beperkt.
    IF c.definition ~* '(^|[^0-9])1([^0-9]|$)'
       AND c.definition ~* '(^|[^0-9])2([^0-9]|$)'
       AND c.definition !~* '(^|[^0-9])3([^0-9]|$)' THEN
      EXECUTE format('ALTER TABLE public.dartboards DROP CONSTRAINT %I', c.conname);
    END IF;
  END LOOP;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.dartboards'::regclass
      AND conname = 'dartboards_board_number_1_to_3_check'
  ) THEN
    ALTER TABLE public.dartboards
      ADD CONSTRAINT dartboards_board_number_1_to_3_check
      CHECK (board_number IN (1, 2, 3));
  END IF;
END;
$block$;

DO $block$
BEGIN
  IF EXISTS (SELECT 1 FROM public.dartboards WHERE board_number = 3) THEN
    UPDATE public.dartboards
    SET name = 'Testbord (laptop)', active = true
    WHERE board_number = 3;
  ELSE
    INSERT INTO public.dartboards (board_number, name, active)
    VALUES (3, 'Testbord (laptop)', true);
  END IF;
END;
$block$;


-- Alle actieve spelers met een gekoppeld app-account aanbieden. De PIN is nodig bij de start op het scorebord, niet bij het versturen van de uitnodiging.
CREATE OR REPLACE FUNCTION public.app_get_challenge_players()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  RETURN (
    SELECT jsonb_build_object(
      'players', coalesce(jsonb_agg(jsonb_build_object(
        'player_id', cp.id,
        'player_name', cp.display_name
      ) ORDER BY cp.display_name, cp.id), '[]'::jsonb)
    )
    FROM public.club_players cp
    WHERE cp.active = true
      AND cp.deleted_at IS NULL
      AND cp.profile_id IS NOT NULL
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_challenge_players() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_challenge_players() TO authenticated;

-- Een Challenge zonder bordreservatie, met twee expliciet gekozen spelers.
-- Beheerders mogen namens twee spelers een uitnodiging aanmaken; gewone spelers
-- moeten zichzelf als Speler 1 kiezen.
CREATE OR REPLACE FUNCTION public.create_challenge_for_players(
  p_player1_id uuid,
  p_player2_id uuid,
  p_starting_score integer DEFAULT 501,
  p_best_of integer DEFAULT 5,
  p_double_out boolean DEFAULT true,
  p_message text DEFAULT NULL,
  p_proposed_at timestamptz DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_mine uuid;
  v_is_admin boolean;
  v_settings jsonb;
  v_challenge_id uuid;
  v_lock bigint;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  v_is_admin := coalesce(public.is_darts_admin(), false);
  v_mine := public.current_club_player();

  IF p_player1_id IS NULL OR p_player2_id IS NULL OR p_player1_id = p_player2_id THEN
    RAISE EXCEPTION 'Kies twee verschillende spelers.';
  END IF;
  IF NOT v_is_admin AND v_mine IS DISTINCT FROM p_player1_id THEN
    RAISE EXCEPTION 'Kies jezelf als Speler 1. Speler 2 ontvangt de uitdaging.';
  END IF;
  IF p_starting_score IS NULL OR p_starting_score NOT IN (301, 501, 701) THEN
    RAISE EXCEPTION 'Ongeldige startscore.';
  END IF;
  IF p_best_of IS NULL OR p_best_of NOT BETWEEN 1 AND 31 OR p_best_of % 2 = 0 THEN
    RAISE EXCEPTION 'Ongeldig wedstrijdformaat.';
  END IF;
  IF p_double_out IS NULL THEN RAISE EXCEPTION 'Kies een geldige Double Out-instelling.'; END IF;
  IF length(coalesce(p_message, '')) > 500 THEN
    RAISE EXCEPTION 'Het bericht mag maximaal 500 tekens bevatten.';
  END IF;
  IF p_proposed_at IS NOT NULL AND p_proposed_at <= now() THEN
    RAISE EXCEPTION 'Kies een datum en uur in de toekomst.';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.club_players cp
    WHERE cp.id = p_player1_id AND cp.active = true AND cp.profile_id IS NOT NULL AND cp.deleted_at IS NULL)
    OR NOT EXISTS (SELECT 1 FROM public.club_players cp
    WHERE cp.id = p_player2_id AND cp.active = true AND cp.profile_id IS NOT NULL AND cp.deleted_at IS NULL) THEN
    RAISE EXCEPTION 'Beide spelers moeten een actief app-account hebben.';
  END IF;
  SELECT settings INTO v_settings
  FROM public.competition_settings
  WHERE competition = 'challenge' AND enabled = true;
  IF NOT FOUND THEN RAISE EXCEPTION 'Challenge Matches zijn uitgeschakeld.'; END IF;
  IF v_settings ? 'starting_scores'
     AND NOT ((v_settings -> 'starting_scores') @> jsonb_build_array(p_starting_score)) THEN
    RAISE EXCEPTION 'Deze startscore is niet toegestaan.';
  END IF;
  IF coalesce((v_settings ->> 'double_out')::boolean, true) AND NOT p_double_out THEN
    RAISE EXCEPTION 'Double Out is verplicht.';
  END IF;

  PERFORM pg_advisory_xact_lock(827364293::bigint);
  FOR v_lock IN
    SELECT lock_key FROM (VALUES
      (hashtextextended('player:' || p_player1_id::text, 0)),
      (hashtextextended('player:' || p_player2_id::text, 0))
    ) AS locks(lock_key) ORDER BY lock_key
  LOOP
    PERFORM pg_advisory_xact_lock(v_lock);
  END LOOP;

  IF EXISTS (SELECT 1 FROM public.darts_matches m
    WHERE m.status IN ('awaiting_start_confirmation', 'in_progress', 'paused', 'awaiting_result_confirmation')
      AND (m.player1_id IN (p_player1_id, p_player2_id) OR m.player2_id IN (p_player1_id, p_player2_id))) THEN
    RAISE EXCEPTION 'Eén van deze spelers speelt momenteel al een wedstrijd.';
  END IF;
  IF EXISTS (SELECT 1 FROM public.challenges c
    WHERE c.status IN ('pending', 'accepted', 'in_progress')
      AND ((c.challenger_id = p_player1_id AND c.opponent_id = p_player2_id)
        OR (c.challenger_id = p_player2_id AND c.opponent_id = p_player1_id))) THEN
    RAISE EXCEPTION 'Er bestaat al een openstaande Challenge tussen deze spelers.';
  END IF;

  INSERT INTO public.challenges (
    challenger_id, opponent_id, starting_score, best_of, double_out,
    message, proposed_at, scheduled_at, status
  ) VALUES (
    p_player1_id, p_player2_id, p_starting_score, p_best_of, p_double_out,
    nullif(trim(coalesce(p_message, '')), ''), p_proposed_at, p_proposed_at, 'pending'
  ) RETURNING id INTO v_challenge_id;

  RETURN jsonb_build_object(
    'success', true, 'challenge_id', v_challenge_id, 'status', 'pending',
    'message', 'Challenge verstuurd. Speler 2 ontvangt de uitnodiging.'
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.create_challenge_for_players(uuid, uuid, integer, integer, boolean, text, timestamptz)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_challenge_for_players(uuid, uuid, integer, integer, boolean, text, timestamptz)
  TO authenticated;

-- Challenge reset: alleen het actieve spel dat aan precies dit apparaat hangt.
-- Geen resultaat/statistieken worden verwerkt en de Challenge krijgt status cancelled.
CREATE OR REPLACE FUNCTION public.reset_board_challenge(
  p_device_token text,
  p_match_id uuid,
  p_expected_revision integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_device_id uuid;
  v_challenge_id uuid;
BEGIN
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  v_device_id := public.verify_board_device(p_device_token);

  UPDATE public.darts_matches
  SET status = 'cancelled',
      board_id = NULL,
      device_id = NULL,
      revision = revision + 1,
      updated_at = now(),
      last_activity_at = now()
  WHERE id = p_match_id
    AND device_id = v_device_id
    AND competition = 'challenge'
    AND status IN ('awaiting_start_confirmation', 'in_progress', 'paused', 'awaiting_result_confirmation')
    AND result_processed = false
    AND revision = p_expected_revision
  RETURNING challenge_id INTO v_challenge_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Alleen een actieve Challenge op dit scorebord kan worden gereset. Ververs het scorebord en probeer opnieuw.';
  END IF;

  UPDATE public.darts_legs
  SET status = 'cancelled'
  WHERE match_id = p_match_id AND status = 'in_progress';

  UPDATE public.club_match_reservation_requests
  SET status = 'cancelled', updated_at = now(), decided_at = now()
  WHERE match_id = p_match_id AND status IN ('pending', 'confirmed');

  DELETE FROM public.club_match_board_bookings WHERE match_id = p_match_id;

  UPDATE public.match_confirmations
  SET invalidated_at = now()
  WHERE match_id = p_match_id AND invalidated_at IS NULL;

  IF v_challenge_id IS NOT NULL THEN
    UPDATE public.challenges
    SET status = 'cancelled', updated_at = now()
    WHERE id = v_challenge_id AND status IN ('pending', 'accepted', 'in_progress');
  END IF;

  RETURN jsonb_build_object('success', true, 'status', 'cancelled', 'match_id', p_match_id);
END;
$function$;
REVOKE ALL ON FUNCTION public.reset_board_challenge(text, uuid, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.reset_board_challenge(text, uuid, integer) TO anon, authenticated;

-- Maak een kalender-Challenge met twee expliciet gekozen spelers.
-- Niet-beheerders kunnen alleen een Challenge voorstellen waarbij zij zelf Speler 1 zijn.
CREATE OR REPLACE FUNCTION public.create_scheduled_challenge_for_players(
  p_player1_id uuid,
  p_player2_id uuid,
  p_board_number smallint,
  p_scheduled_at timestamptz,
  p_duration_minutes integer DEFAULT 90,
  p_starting_score integer DEFAULT 501,
  p_best_of integer DEFAULT 9,
  p_double_out boolean DEFAULT true,
  p_message text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_mine uuid;
  v_is_admin boolean;
  v_board_id uuid;
  v_settings jsonb;
  v_finish_at timestamptz;
  v_local_date date;
  v_local_start time;
  v_latest_finish timestamptz;
  v_lock bigint;
  v_challenge_id uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Je moet ingelogd zijn.';
  END IF;

  v_is_admin := coalesce(public.is_darts_admin(), false);
  v_mine := public.current_club_player();
  IF NOT v_is_admin AND v_mine IS DISTINCT FROM p_player1_id THEN
    RAISE EXCEPTION 'Kies jezelf als Speler 1. Speler 2 ontvangt de uitdaging.';
  END IF;

  IF p_player1_id IS NULL OR p_player2_id IS NULL OR p_player1_id = p_player2_id THEN
    RAISE EXCEPTION 'Kies twee verschillende spelers.';
  END IF;
  IF p_board_number IS NULL OR p_board_number NOT IN (1, 2) THEN
    RAISE EXCEPTION 'Kies Bord 1 of Bord 2. Het derde bord is uitsluitend voor laptoptests.';
  END IF;
  IF p_duration_minutes IS NULL OR p_duration_minutes NOT IN (30, 60, 90, 120) THEN
    RAISE EXCEPTION 'Ongeldige speelduur.';
  END IF;
  IF p_scheduled_at IS NULL OR p_scheduled_at <= now() THEN
    RAISE EXCEPTION 'Kies een tijdstip in de toekomst.';
  END IF;
  IF p_starting_score IS NULL OR p_starting_score NOT IN (301, 501, 701) THEN
    RAISE EXCEPTION 'Ongeldige startscore.';
  END IF;
  IF p_best_of IS NULL OR p_best_of NOT BETWEEN 1 AND 31 OR p_best_of % 2 = 0 THEN
    RAISE EXCEPTION 'Ongeldig wedstrijdformaat.';
  END IF;
  IF length(coalesce(p_message, '')) > 500 THEN
    RAISE EXCEPTION 'Het bericht mag maximaal 500 tekens bevatten.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.club_players cp
    WHERE cp.id = p_player1_id AND cp.active = true
      AND cp.profile_id IS NOT NULL AND cp.deleted_at IS NULL
  ) OR NOT EXISTS (
    SELECT 1 FROM public.club_players cp
    WHERE cp.id = p_player2_id AND cp.active = true
      AND cp.profile_id IS NOT NULL AND cp.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Beide spelers moeten een actief app-account hebben.';
  END IF;
  SELECT settings INTO v_settings
  FROM public.competition_settings
  WHERE competition = 'challenge' AND enabled = true;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Challenge Matches zijn uitgeschakeld.';
  END IF;
  IF v_settings ? 'starting_scores'
     AND NOT ((v_settings -> 'starting_scores') @> jsonb_build_array(p_starting_score)) THEN
    RAISE EXCEPTION 'Deze startscore is niet toegestaan.';
  END IF;
  IF coalesce((v_settings ->> 'double_out')::boolean, true) AND NOT p_double_out THEN
    RAISE EXCEPTION 'Double Out is verplicht.';
  END IF;

  SELECT d.id INTO v_board_id
  FROM public.dartboards d
  WHERE d.board_number = p_board_number AND d.active = true
  LIMIT 1;
  IF v_board_id IS NULL THEN
    RAISE EXCEPTION 'Dit dartbord is niet actief.';
  END IF;

  v_finish_at := p_scheduled_at + make_interval(mins => p_duration_minutes);
  v_local_date := (p_scheduled_at AT TIME ZONE 'Europe/Brussels')::date;
  v_local_start := (p_scheduled_at AT TIME ZONE 'Europe/Brussels')::time;
  v_latest_finish := CASE
    WHEN v_local_start < time '01:00'
      THEN (v_local_date::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels'
    ELSE ((v_local_date + 1)::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels'
  END;

  PERFORM pg_advisory_xact_lock(827364293::bigint);
  FOR v_lock IN
    SELECT lock_key
    FROM (VALUES
      (hashtextextended('board:' || p_board_number::text, 0)),
      (hashtextextended('player:' || p_player1_id::text, 0)),
      (hashtextextended('player:' || p_player2_id::text, 0))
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
      OR b.player1_id IN (p_player1_id, p_player2_id)
      OR b.player2_id IN (p_player1_id, p_player2_id))
      AND tstzrange(b.scheduled_at, b.scheduled_at + make_interval(mins => b.duration_minutes), '[)')
          && tstzrange(p_scheduled_at, v_finish_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.club_match_reservation_requests q
    WHERE q.status IN ('pending', 'confirmed')
      AND (q.board_number = p_board_number
        OR q.player1_id IN (p_player1_id, p_player2_id)
        OR q.player2_id IN (p_player1_id, p_player2_id))
      AND tstzrange(q.scheduled_at, q.scheduled_at + make_interval(mins => q.duration_minutes), '[)')
          && tstzrange(p_scheduled_at, v_finish_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.challenges c
    WHERE c.status = 'pending' AND c.proposed_board_number IS NOT NULL
      AND (c.proposed_board_number = p_board_number
        OR c.challenger_id IN (p_player1_id, p_player2_id)
        OR c.opponent_id IN (p_player1_id, p_player2_id))
      AND tstzrange(c.proposed_at, c.proposed_at + make_interval(mins => c.proposed_duration_minutes), '[)')
          && tstzrange(p_scheduled_at, v_finish_at, '[)')
  ) THEN
    RAISE EXCEPTION 'Dit bord of één van de spelers is op dat tijdstip al gereserveerd of voorgesteld.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.darts_matches m
    WHERE m.status IN ('awaiting_start_confirmation', 'in_progress', 'paused', 'awaiting_result_confirmation')
      AND (m.board_id = v_board_id
        OR m.player1_id IN (p_player1_id, p_player2_id)
        OR m.player2_id IN (p_player1_id, p_player2_id))
  ) THEN
    RAISE EXCEPTION 'Eén van de spelers of dit dartbord is momenteel in gebruik op een tablet.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.challenges c
    WHERE c.status IN ('pending', 'accepted', 'in_progress')
      AND ((c.challenger_id = p_player1_id AND c.opponent_id = p_player2_id)
        OR (c.challenger_id = p_player2_id AND c.opponent_id = p_player1_id))
  ) THEN
    RAISE EXCEPTION 'Er bestaat al een openstaande Challenge tussen deze spelers.';
  END IF;

  INSERT INTO public.challenges (
    challenger_id, opponent_id, starting_score, best_of, double_out,
    message, proposed_at, scheduled_at, proposed_board_number, proposed_duration_minutes, status
  ) VALUES (
    p_player1_id, p_player2_id, p_starting_score, p_best_of, p_double_out,
    nullif(trim(coalesce(p_message, '')), ''), p_scheduled_at, p_scheduled_at,
    p_board_number, p_duration_minutes, 'pending'
  )
  RETURNING id INTO v_challenge_id;

  RETURN jsonb_build_object(
    'success', true,
    'challenge_id', v_challenge_id,
    'status', 'pending',
    'message', 'Challenge en reservatievoorstel verstuurd. Speler 2 moet de uitdaging en het bordmoment goedkeuren.'
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.create_scheduled_challenge_for_players(uuid, uuid, smallint, timestamptz, integer, integer, integer, boolean, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_scheduled_challenge_for_players(uuid, uuid, smallint, timestamptz, integer, integer, integer, boolean, text)
  TO authenticated;

COMMIT;
NOTIFY pgrst, 'reload schema';
