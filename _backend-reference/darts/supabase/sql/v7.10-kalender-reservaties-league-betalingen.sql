-- Bal Enzo Darts V7.10
-- League/Challenge-kalenderreservaties met dubbele spelersbevestiging,
-- server-side conflictpreventie en League-betalingsbeheer.
-- Vereist de bestaande V7.9-databasestap (kalender/board_blackouts).
-- Uitvoeren als database-eigenaar via Supabase SQL Editor.

BEGIN;

-- ============================================================================
-- 1. Tweestapsreservaties: voorstel + goedkeuring tegenstander
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.club_match_reservation_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id uuid NOT NULL REFERENCES public.darts_matches(id) ON DELETE CASCADE,
  board_number smallint NOT NULL CHECK (board_number IN (1, 2)),
  player1_id uuid NOT NULL REFERENCES public.club_players(id) ON DELETE RESTRICT,
  player2_id uuid NOT NULL REFERENCES public.club_players(id) ON DELETE RESTRICT,
  proposer_player_id uuid NOT NULL REFERENCES public.club_players(id) ON DELETE RESTRICT,
  opponent_player_id uuid NOT NULL REFERENCES public.club_players(id) ON DELETE RESTRICT,
  competition text NOT NULL CHECK (competition IN ('league', 'challenge')),
  scheduled_at timestamptz NOT NULL,
  duration_minutes integer NOT NULL DEFAULT 90 CHECK (duration_minutes IN (60, 90, 120, 150, 180)),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'declined', 'cancelled')),
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  proposer_approved_at timestamptz NOT NULL DEFAULT now(),
  opponent_approved_at timestamptz,
  responded_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  decided_at timestamptz,
  CHECK (player1_id <> player2_id),
  CHECK (proposer_player_id <> opponent_player_id),
  CHECK (proposer_player_id IN (player1_id, player2_id)),
  CHECK (opponent_player_id IN (player1_id, player2_id)),
  CHECK ((status = 'confirmed' AND opponent_approved_at IS NOT NULL)
      OR status <> 'confirmed')
);

CREATE UNIQUE INDEX IF NOT EXISTS club_match_reservation_requests_active_match_uidx
  ON public.club_match_reservation_requests(match_id)
  WHERE status IN ('pending', 'confirmed');
CREATE INDEX IF NOT EXISTS club_match_reservation_requests_pending_time_idx
  ON public.club_match_reservation_requests(status, scheduled_at)
  WHERE status = 'pending';
CREATE INDEX IF NOT EXISTS club_match_reservation_requests_players_idx
  ON public.club_match_reservation_requests(player1_id, player2_id, scheduled_at);

ALTER TABLE public.club_match_reservation_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.club_match_reservation_requests FROM PUBLIC, anon, authenticated;

-- Alle interacties met reservatieverzoeken verlopen uitsluitend via de beveiligde RPC's.

CREATE OR REPLACE FUNCTION public.app_get_board_calendar(p_from date, p_to date)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_result jsonb;
  v_my_player uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Je moet ingelogd zijn.';
  END IF;
  IF p_from IS NULL OR p_to IS NULL OR p_to < p_from OR p_to > p_from + 90 THEN
    RAISE EXCEPTION 'Ongeldige kalenderperiode.';
  END IF;

  SELECT cp.id INTO v_my_player
  FROM public.club_players cp
  WHERE cp.profile_id = auth.uid() AND cp.active = true
  LIMIT 1;

  SELECT jsonb_build_object(
    'my_player_id', v_my_player,
    'reservations', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', r.id,
        'match_id', r.match_id,
        'board_number', r.board_number,
        'player1_id', r.player1_id,
        'player2_id', r.player2_id,
        'player1_name', COALESCE(p1.display_name, concat_ws(' ', p1.first_name, p1.last_name)),
        'player2_name', COALESCE(p2.display_name, concat_ws(' ', p2.first_name, p2.last_name)),
        'competition', r.competition,
        'scheduled_at', r.scheduled_at,
        'duration_minutes', r.duration_minutes
      ) ORDER BY r.scheduled_at, r.board_number)
      FROM public.club_match_board_bookings r
      JOIN public.club_players p1 ON p1.id = r.player1_id
      JOIN public.club_players p2 ON p2.id = r.player2_id
      WHERE r.scheduled_at < (((p_to + 1)::timestamp) AT TIME ZONE 'Europe/Brussels')
        AND r.scheduled_at + make_interval(mins => r.duration_minutes)
            > (p_from::timestamp AT TIME ZONE 'Europe/Brussels')
    ), '[]'::jsonb),
    'pending_reservations', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', q.id,
        'match_id', q.match_id,
        'board_number', q.board_number,
        'player1_id', q.player1_id,
        'player2_id', q.player2_id,
        'player1_name', COALESCE(p1.display_name, concat_ws(' ', p1.first_name, p1.last_name)),
        'player2_name', COALESCE(p2.display_name, concat_ws(' ', p2.first_name, p2.last_name)),
        'proposer_player_id', q.proposer_player_id,
        'opponent_player_id', q.opponent_player_id,
        'proposer_name', COALESCE(proposer.display_name, concat_ws(' ', proposer.first_name, proposer.last_name)),
        'opponent_name', COALESCE(opponent.display_name, concat_ws(' ', opponent.first_name, opponent.last_name)),
        'competition', q.competition,
        'scheduled_at', q.scheduled_at,
        'duration_minutes', q.duration_minutes,
        'status', q.status,
        'created_at', q.created_at,
        'can_respond', (v_my_player = q.opponent_player_id),
        'can_cancel', (v_my_player = q.proposer_player_id)
      ) ORDER BY q.scheduled_at)
      FROM public.club_match_reservation_requests q
      JOIN public.club_players p1 ON p1.id = q.player1_id
      JOIN public.club_players p2 ON p2.id = q.player2_id
      JOIN public.club_players proposer ON proposer.id = q.proposer_player_id
      JOIN public.club_players opponent ON opponent.id = q.opponent_player_id
      WHERE q.status = 'pending'
        AND q.scheduled_at + make_interval(mins => q.duration_minutes) > now()
        AND v_my_player IN (q.player1_id, q.player2_id)
        AND q.scheduled_at < (((p_to + 1)::timestamp) AT TIME ZONE 'Europe/Brussels')
        AND q.scheduled_at + make_interval(mins => q.duration_minutes)
            > (p_from::timestamp AT TIME ZONE 'Europe/Brussels')
    ), '[]'::jsonb),
    'blackouts', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', b.id, 'match_date', b.match_date, 'club_name', b.club_name,
        'opponent_name', b.opponent_name, 'division', b.division
      ) ORDER BY b.match_date, b.club_name)
      FROM public.board_blackouts b
      WHERE b.match_date BETWEEN p_from - 1 AND p_to
    ), '[]'::jsonb)
  ) INTO v_result;

  RETURN v_result;
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_board_calendar(date, date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_board_calendar(date, date) TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_bookable_matches()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_mine uuid;
  v_result jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Je moet ingelogd zijn.';
  END IF;

  -- Een voorstel dat volledig is verstreken, houdt de match niet geblokkeerd.
  UPDATE public.club_match_reservation_requests
  SET status = 'cancelled', updated_at = now(), decided_at = now()
  WHERE status = 'pending'
    AND scheduled_at + make_interval(mins => duration_minutes) <= now();

  SELECT cp.id INTO v_mine
  FROM public.club_players cp
  WHERE cp.profile_id = auth.uid() AND cp.active = true
  LIMIT 1;
  IF v_mine IS NULL THEN
    RAISE EXCEPTION 'Je account is nog niet gekoppeld aan een actief clubspelersprofiel.';
  END IF;

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', m.id,
    'competition', m.competition,
    'season_id', m.season_id,
    'division_id', m.division_id,
    'player1_id', m.player1_id,
    'player2_id', m.player2_id,
    'player1_name', m.player1_name,
    'player2_name', m.player2_name,
    'scheduled_at', m.scheduled_at,
    'status', m.status,
    'starting_score', m.starting_score,
    'best_of', m.best_of,
    'double_out', m.double_out
  ) ORDER BY m.scheduled_at NULLS LAST, m.created_at, m.id), '[]'::jsonb)
  INTO v_result
  FROM public.darts_matches m
  JOIN public.club_players cp1 ON cp1.id = m.player1_id AND cp1.active = true
  JOIN public.club_players cp2 ON cp2.id = m.player2_id AND cp2.active = true
  JOIN public.competition_settings cs ON cs.competition = m.competition AND cs.enabled = true
  LEFT JOIN public.competition_seasons s ON s.id = m.season_id
  LEFT JOIN public.challenges ch ON ch.id = m.challenge_id
  WHERE m.competition IN ('league', 'challenge')
    AND m.status IN ('scheduled', 'postponed')
    AND (m.competition <> 'league' OR s.status = 'active')
    AND m.board_id IS NULL
    AND v_mine IN (m.player1_id, m.player2_id)
    AND (m.competition <> 'challenge' OR ch.status = 'accepted')
    AND NOT EXISTS (
      SELECT 1 FROM public.club_match_board_bookings b WHERE b.match_id = m.id
    )
    AND NOT EXISTS (
      SELECT 1 FROM public.club_match_reservation_requests q
      WHERE q.match_id = m.id AND q.status IN ('pending', 'confirmed')
    );

  RETURN v_result;
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_bookable_matches() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_bookable_matches() TO authenticated;

-- Locks op bord, beide spelers én match worden in dezelfde gesorteerde volgorde
-- genomen door alle drie de RPC's. Daardoor kunnen gelijktijdige voorstellen en
-- goedkeuringen niet dezelfde capaciteit dubbel reserveren.

CREATE OR REPLACE FUNCTION public.create_board_reservation(
  p_board_number smallint,
  p_match_id uuid,
  p_scheduled_at timestamptz,
  p_duration_minutes integer DEFAULT 90
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_mine uuid;
  v_opponent uuid;
  v_opponent_has_account boolean;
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
  IF p_duration_minutes IS NULL OR p_duration_minutes NOT IN (60, 90, 120, 150, 180) THEN
    RAISE EXCEPTION 'Ongeldige speelduur.';
  END IF;
  IF p_scheduled_at IS NULL OR p_scheduled_at <= now() THEN
    RAISE EXCEPTION 'Kies een tijdstip in de toekomst.';
  END IF;

  SELECT cp.id INTO v_mine
  FROM public.club_players cp
  WHERE cp.profile_id = auth.uid() AND cp.active = true
  LIMIT 1;
  IF v_mine IS NULL THEN RAISE EXCEPTION 'Je account is nog niet gekoppeld aan een actief clubspelersprofiel.'; END IF;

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
  IF v_mine NOT IN (v_game.player1_id, v_game.player2_id) THEN
    RAISE EXCEPTION 'Je bent geen speler in deze wedstrijd.';
  END IF;

  v_opponent := CASE WHEN v_game.player1_id = v_mine THEN v_game.player2_id ELSE v_game.player1_id END;
  SELECT (cp.active AND cp.profile_id IS NOT NULL) INTO v_opponent_has_account
  FROM public.club_players cp WHERE cp.id = v_opponent;
  IF COALESCE(v_opponent_has_account, false) = false THEN
    RAISE EXCEPTION 'Je tegenstander heeft nog geen actief appaccount gekoppeld. Laat eerst het clubspelersprofiel koppelen.';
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

  IF to_regprocedure('public.v7_queue_push(uuid[],text,text,text)') IS NOT NULL THEN
    EXECUTE 'SELECT public.v7_queue_push($1, $2, $3, $4)'
      USING ARRAY[v_opponent]::uuid[], 'Voorstel voor wedstrijdreservatie',
            'Je tegenstander stelt een datum, uur en dartbord voor. Bevestig of weiger in de kalender.', '#boards';
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'request_id', v_created.id,
    'status', v_created.status,
    'message', 'Voorstel verstuurd. De reservatie wordt pas definitief na goedkeuring door je tegenstander.'
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.create_board_reservation(smallint, uuid, timestamptz, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_board_reservation(smallint, uuid, timestamptz, integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.respond_board_reservation_request(
  p_request_id uuid,
  p_accept boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_mine uuid;
  v_request public.club_match_reservation_requests%ROWTYPE;
  v_game public.darts_matches%ROWTYPE;
  v_board_id uuid;
  v_finish_at timestamptz;
  v_lock bigint;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  IF p_accept IS NULL THEN RAISE EXCEPTION 'Kies goedkeuren of weigeren.'; END IF;

  SELECT cp.id INTO v_mine
  FROM public.club_players cp
  WHERE cp.profile_id = auth.uid() AND cp.active = true
  LIMIT 1;
  IF v_mine IS NULL THEN RAISE EXCEPTION 'Je account is nog niet gekoppeld aan een actief clubspelersprofiel.'; END IF;

  -- Zelfde globale transactievergrendeling als de tablet-startfunctie.
  PERFORM pg_advisory_xact_lock(827364293::bigint);

  SELECT * INTO v_request
  FROM public.club_match_reservation_requests q
  WHERE q.id = p_request_id
  FOR UPDATE;
  IF NOT FOUND OR v_request.status <> 'pending' THEN
    RAISE EXCEPTION 'Dit voorstel is niet meer beschikbaar.';
  END IF;
  IF v_mine <> v_request.opponent_player_id THEN
    RAISE EXCEPTION 'Alleen de uitgenodigde tegenstander kan dit voorstel beantwoorden.';
  END IF;

  -- Weigeren blijft mogelijk, ook wanneer de onderliggende match intussen
  -- administratief werd geannuleerd of afgesloten.
  IF NOT p_accept THEN
    UPDATE public.club_match_reservation_requests
    SET status = 'declined', responded_by = auth.uid(), updated_at = now(), decided_at = now()
    WHERE id = v_request.id;

    IF to_regprocedure('public.v7_queue_push(uuid[],text,text,text)') IS NOT NULL THEN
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
  IF NOT EXISTS (
    SELECT 1 FROM public.club_players cp
    WHERE cp.id = v_request.proposer_player_id
      AND cp.active = true
      AND cp.profile_id = v_request.created_by
  ) OR NOT EXISTS (
    SELECT 1 FROM public.club_players cp
    WHERE cp.id = v_request.opponent_player_id
      AND cp.active = true
      AND cp.profile_id = auth.uid()
  ) THEN
    RAISE EXCEPTION 'Eén van de spelers is niet langer actief aan een appaccount gekoppeld. Vraag een nieuw voorstel aan.';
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

  IF to_regprocedure('public.v7_queue_push(uuid[],text,text,text)') IS NOT NULL THEN
    EXECUTE 'SELECT public.v7_queue_push($1, $2, $3, $4)'
      USING ARRAY[v_request.proposer_player_id]::uuid[], 'Wedstrijdreservatie goedgekeurd',
            'Beide spelers hebben de datum, het uur en het dartbord bevestigd. De reservatie staat in de kalender.', '#boards';
  END IF;

  RETURN jsonb_build_object('success', true, 'status', 'confirmed', 'message', 'Goedgekeurd. De reservatie staat nu definitief in de kalender.');
END;
$function$;
REVOKE ALL ON FUNCTION public.respond_board_reservation_request(uuid, boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.respond_board_reservation_request(uuid, boolean) TO authenticated;

CREATE OR REPLACE FUNCTION public.cancel_board_reservation_request(p_request_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_request public.club_match_reservation_requests%ROWTYPE;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  SELECT * INTO v_request
  FROM public.club_match_reservation_requests q
  WHERE q.id = p_request_id
  FOR UPDATE;
  IF NOT FOUND OR v_request.status <> 'pending' THEN
    RAISE EXCEPTION 'Dit voorstel kan niet meer worden ingetrokken.';
  END IF;
  IF v_request.created_by <> auth.uid() THEN
    RAISE EXCEPTION 'Alleen de speler die het voorstel deed kan het intrekken.';
  END IF;

  UPDATE public.club_match_reservation_requests
  SET status = 'cancelled', updated_at = now(), decided_at = now()
  WHERE id = v_request.id;

  IF to_regprocedure('public.v7_queue_push(uuid[],text,text,text)') IS NOT NULL THEN
    EXECUTE 'SELECT public.v7_queue_push($1, $2, $3, $4)'
      USING ARRAY[v_request.opponent_player_id]::uuid[], 'Reservatievoorstel ingetrokken',
            'Het eerder voorgestelde moment is door de andere speler ingetrokken.', '#boards';
  END IF;

  RETURN jsonb_build_object('success', true, 'status', 'cancelled');
END;
$function$;
REVOKE ALL ON FUNCTION public.cancel_board_reservation_request(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_board_reservation_request(uuid) TO authenticated;

-- Een uitgestelde/geannuleerde match mag geen oude bevestigde reservatie
-- achterlaten. Bij een Challenge die vervalt, wordt dezelfde boeking vrijgegeven.
CREATE OR REPLACE FUNCTION public.v710_release_match_calendar_booking()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF NEW.status IS DISTINCT FROM OLD.status
     AND NEW.status IN ('postponed', 'cancelled') THEN
    UPDATE public.club_match_reservation_requests
    SET status = 'cancelled', updated_at = now(), decided_at = now()
    WHERE match_id = NEW.id AND status IN ('pending', 'confirmed');

    DELETE FROM public.club_match_board_bookings
    WHERE match_id = NEW.id;
  END IF;
  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION public.v710_release_match_calendar_booking() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS v710_release_match_calendar_booking ON public.darts_matches;
CREATE TRIGGER v710_release_match_calendar_booking
AFTER UPDATE OF status ON public.darts_matches
FOR EACH ROW
WHEN (NEW.status IN ('postponed', 'cancelled') AND NEW.status IS DISTINCT FROM OLD.status)
EXECUTE FUNCTION public.v710_release_match_calendar_booking();

CREATE OR REPLACE FUNCTION public.v710_release_challenge_calendar_booking()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF NEW.status IS DISTINCT FROM OLD.status
     AND NEW.status IN ('declined', 'cancelled') THEN
    UPDATE public.club_match_reservation_requests q
    SET status = 'cancelled', updated_at = now(), decided_at = now()
    FROM public.darts_matches m
    WHERE m.challenge_id = NEW.id
      AND q.match_id = m.id
      AND q.status IN ('pending', 'confirmed');

    DELETE FROM public.club_match_board_bookings b
    USING public.darts_matches m
    WHERE m.challenge_id = NEW.id AND b.match_id = m.id;
  END IF;
  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION public.v710_release_challenge_calendar_booking() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS v710_release_challenge_calendar_booking ON public.challenges;
CREATE TRIGGER v710_release_challenge_calendar_booking
AFTER UPDATE OF status ON public.challenges
FOR EACH ROW
WHEN (NEW.status IN ('declined', 'cancelled') AND NEW.status IS DISTINCT FROM OLD.status)
EXECUTE FUNCTION public.v710_release_challenge_calendar_booking();

-- ============================================================================
-- 2. League-betalingen: vaste bijdrage van EUR 10 per ingeschreven speler
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.league_player_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  season_id uuid NOT NULL REFERENCES public.competition_seasons(id) ON DELETE CASCADE,
  player_id uuid NOT NULL REFERENCES public.club_players(id) ON DELETE RESTRICT,
  amount_eur numeric(8,2) NOT NULL DEFAULT 10.00 CHECK (amount_eur = 10.00),
  paid_at date,
  paid_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (season_id, player_id)
);
CREATE INDEX IF NOT EXISTS league_player_payments_season_paid_idx
  ON public.league_player_payments(season_id, paid_at, player_id);
ALTER TABLE public.league_player_payments ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.league_player_payments FROM PUBLIC, anon, authenticated;

-- Bestaande League-inschrijvingen krijgen initieel de status 'nog te betalen'.
INSERT INTO public.league_player_payments(season_id, player_id, amount_eur)
SELECT e.season_id, e.player_id, 10.00
FROM public.league_entries e
ON CONFLICT (season_id, player_id) DO NOTHING;

CREATE OR REPLACE FUNCTION public.v710_seed_league_payment()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  INSERT INTO public.league_player_payments(season_id, player_id, amount_eur)
  VALUES (NEW.season_id, NEW.player_id, 10.00)
  ON CONFLICT (season_id, player_id) DO NOTHING;
  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION public.v710_seed_league_payment() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS v710_seed_league_payment ON public.league_entries;
CREATE TRIGGER v710_seed_league_payment
AFTER INSERT ON public.league_entries
FOR EACH ROW EXECUTE FUNCTION public.v710_seed_league_payment();

CREATE OR REPLACE FUNCTION public.admin_get_league_payment_data(
  p_season_id uuid DEFAULT NULL,
  p_division_id uuid DEFAULT NULL,
  p_status text DEFAULT 'all'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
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
  JOIN public.club_players cp ON cp.id = e.player_id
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
  JOIN public.club_players cp ON cp.id = e.player_id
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
REVOKE ALL ON FUNCTION public.admin_get_league_payment_data(uuid, uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.admin_get_league_payment_data(uuid, uuid, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_set_league_payment(
  p_season_id uuid,
  p_player_id uuid,
  p_paid boolean,
  p_paid_at date DEFAULT NULL,
  p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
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
REVOKE ALL ON FUNCTION public.admin_set_league_payment(uuid, uuid, boolean, date, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.admin_set_league_payment(uuid, uuid, boolean, date, text) TO authenticated;

NOTIFY pgrst, 'reload schema';
COMMIT;
