-- Bal Enzo Darts V7.10.3
-- Nieuwe Challenge rechtstreeks vanuit de bordkalender voorstellen.
-- De uitnodiging bevat ook datum, uur, bord en speelduur.
-- Bij aanvaarding door de tegenstander wordt de bordboeking definitief.
-- Vereist: V7.9-kalender en V7.10-reservatiemigratie zijn reeds uitgevoerd.
-- Voer dit bestand als database-eigenaar uit via de Supabase SQL Editor.

BEGIN;

-- ============================================================================
-- 1. Bewaar het bord en de speelduur bij een nieuwe kalender-Challenge.
--    Bestaande gewone Challenges blijven ongewijzigd (NULL in beide velden).
-- ============================================================================

ALTER TABLE public.challenges
  ADD COLUMN IF NOT EXISTS proposed_board_number smallint;

ALTER TABLE public.challenges
  ADD COLUMN IF NOT EXISTS proposed_duration_minutes integer;

DO $constraints$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.challenges'::regclass
      AND conname = 'challenges_proposed_board_number_check'
  ) THEN
    ALTER TABLE public.challenges
      ADD CONSTRAINT challenges_proposed_board_number_check
      CHECK (proposed_board_number IS NULL OR proposed_board_number IN (1, 2));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.challenges'::regclass
      AND conname = 'challenges_proposed_duration_minutes_check'
  ) THEN
    ALTER TABLE public.challenges
      ADD CONSTRAINT challenges_proposed_duration_minutes_check
      CHECK (
        proposed_duration_minutes IS NULL
        OR proposed_duration_minutes IN (60, 90, 120, 150, 180)
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.challenges'::regclass
      AND conname = 'challenges_calendar_proposal_pair_check'
  ) THEN
    ALTER TABLE public.challenges
      ADD CONSTRAINT challenges_calendar_proposal_pair_check
      CHECK (
        (proposed_board_number IS NULL AND proposed_duration_minutes IS NULL)
        OR
        (proposed_board_number IS NOT NULL AND proposed_duration_minutes IS NOT NULL)
      );
  END IF;
END;
$constraints$;

CREATE INDEX IF NOT EXISTS challenges_pending_calendar_proposals_idx
  ON public.challenges(proposed_board_number, proposed_at)
  WHERE status = 'pending' AND proposed_board_number IS NOT NULL;

-- ============================================================================
-- 2. Beveiligde RPC voor een nieuwe Challenge mét kalender-/bordvoorstel.
--    Hergebruikt de bestaande create_challenge-validatie en notificatietrigger.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_scheduled_challenge(
  p_opponent_id uuid,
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
  v_board_id uuid;
  v_finish_at timestamptz;
  v_local_date date;
  v_local_start time;
  v_latest_finish timestamptz;
  v_created jsonb;
  v_challenge_id uuid;
  v_lock bigint;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Je moet ingelogd zijn.';
  END IF;

  v_mine := public.current_club_player();
  IF v_mine IS NULL THEN
    RAISE EXCEPTION 'Je account is nog niet gekoppeld aan een actief clubspelersprofiel.';
  END IF;
  IF p_opponent_id IS NULL OR p_opponent_id = v_mine THEN
    RAISE EXCEPTION 'Kies een geldige tegenstander.';
  END IF;
  IF p_board_number IS NULL OR p_board_number NOT IN (1, 2) THEN
    RAISE EXCEPTION 'Kies Bord 1 of Bord 2.';
  END IF;
  IF p_duration_minutes IS NULL
     OR p_duration_minutes NOT IN (60, 90, 120, 150, 180) THEN
    RAISE EXCEPTION 'Ongeldige speelduur.';
  END IF;
  IF p_scheduled_at IS NULL OR p_scheduled_at <= now() THEN
    RAISE EXCEPTION 'Kies een tijdstip in de toekomst.';
  END IF;

  SELECT d.id INTO v_board_id
  FROM public.dartboards d
  WHERE d.board_number = p_board_number AND d.active = true
  LIMIT 1;
  IF v_board_id IS NULL THEN
    RAISE EXCEPTION 'Dit dartbord is niet actief.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.club_players cp
    WHERE cp.id = p_opponent_id
      AND cp.active = true
      AND cp.profile_id IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Deze speler kan geen uitdagingen ontvangen. De tegenstander moet eerst een appaccount koppelen.';
  END IF;

  v_finish_at := p_scheduled_at + make_interval(mins => p_duration_minutes);
  v_local_date := (p_scheduled_at AT TIME ZONE 'Europe/Brussels')::date;
  v_local_start := (p_scheduled_at AT TIME ZONE 'Europe/Brussels')::time;
  v_latest_finish := CASE
    WHEN v_local_start < time '01:00'
      THEN (v_local_date::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels'
    ELSE ((v_local_date + 1)::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels'
  END;

  -- Zelfde globale transactievergrendeling als de bestaande V7.10-RPC's.
  -- Zo kunnen een Challenge-voorstel, gewone kalenderreservatie en tabletstart
  -- elkaar niet gelijktijdig passeren.
  PERFORM pg_advisory_xact_lock(827364293::bigint);

  -- Dezelfde gesorteerde bord-/spelerslocks als de V7.10-reservatie-RPC's.
  FOR v_lock IN
    SELECT lock_key
    FROM (VALUES
      (hashtextextended('board:' || p_board_number::text, 0)),
      (hashtextextended('player:' || v_mine::text, 0)),
      (hashtextextended('player:' || p_opponent_id::text, 0))
    ) AS locks(lock_key)
    ORDER BY lock_key
  LOOP
    PERFORM pg_advisory_xact_lock(v_lock);
  END LOOP;

  IF (v_local_start >= time '01:00' AND v_local_start < time '08:00')
     OR v_local_start > time '23:00'
     OR v_finish_at > v_latest_finish THEN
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
    WHERE (
      b.board_number = p_board_number
      OR b.player1_id IN (v_mine, p_opponent_id)
      OR b.player2_id IN (v_mine, p_opponent_id)
    )
    AND tstzrange(b.scheduled_at, b.scheduled_at + make_interval(mins => b.duration_minutes), '[)')
        && tstzrange(p_scheduled_at, v_finish_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.club_match_reservation_requests q
    WHERE q.status IN ('pending', 'confirmed')
      AND (
        q.board_number = p_board_number
        OR q.player1_id IN (v_mine, p_opponent_id)
        OR q.player2_id IN (v_mine, p_opponent_id)
      )
      AND tstzrange(q.scheduled_at, q.scheduled_at + make_interval(mins => q.duration_minutes), '[)')
          && tstzrange(p_scheduled_at, v_finish_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.challenges c
    WHERE c.status = 'pending'
      AND c.proposed_board_number IS NOT NULL
      AND (
        c.proposed_board_number = p_board_number
        OR c.challenger_id IN (v_mine, p_opponent_id)
        OR c.opponent_id IN (v_mine, p_opponent_id)
      )
      AND tstzrange(
        c.proposed_at,
        c.proposed_at + make_interval(mins => c.proposed_duration_minutes), '[)'
      ) && tstzrange(p_scheduled_at, v_finish_at, '[)')
  ) THEN
    RAISE EXCEPTION 'Dit bord of één van de spelers is op dat tijdstip al gereserveerd of voorgesteld.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.darts_matches busy
    WHERE busy.status IN (
      'awaiting_start_confirmation', 'in_progress', 'paused', 'awaiting_result_confirmation'
    )
    AND (
      busy.board_id = v_board_id
      OR busy.player1_id IN (v_mine, p_opponent_id)
      OR busy.player2_id IN (v_mine, p_opponent_id)
    )
  ) THEN
    RAISE EXCEPTION 'Eén van de spelers of dit dartbord is momenteel in gebruik op een tablet.';
  END IF;

  -- De bestaande RPC controleert competitie-instellingen, startscore,
  -- wedstrijdformaat, Double Out en dubbele openstaande uitdagingen.
  v_created := public.create_challenge(
    p_opponent_id,
    p_starting_score,
    p_best_of,
    p_double_out,
    p_message,
    p_scheduled_at
  );
  v_challenge_id := (v_created ->> 'challenge_id')::uuid;
  IF v_challenge_id IS NULL THEN
    RAISE EXCEPTION 'De Challenge kon niet worden aangemaakt.';
  END IF;

  UPDATE public.challenges
  SET proposed_board_number = p_board_number,
      proposed_duration_minutes = p_duration_minutes
  WHERE id = v_challenge_id;

  RETURN jsonb_build_object(
    'success', true,
    'challenge_id', v_challenge_id,
    'status', 'pending',
    'message', 'Challenge en reservatievoorstel verstuurd. De tegenstander moet de uitdaging én het voorgestelde bordmoment goedkeuren.'
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.create_scheduled_challenge(uuid, smallint, timestamptz, integer, integer, integer, boolean, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_scheduled_challenge(uuid, smallint, timestamptz, integer, integer, integer, boolean, text)
  TO authenticated;

-- ============================================================================
-- 3. Voorkom dat een andere reservatie een pending Challenge-voorstel kruist.
--    De triggers beschermen zowel voorstelverzoeken als definitieve boekingen.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.v7103_guard_reservation_against_challenge_proposals()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_board_number smallint;
  v_player1 uuid;
  v_player2 uuid;
  v_start timestamptz;
  v_finish timestamptz;
BEGIN
  -- Een weigering, annulering of intrekking moet altijd kunnen doorgaan.
  IF TG_TABLE_NAME = 'club_match_reservation_requests' THEN
    IF NEW.status NOT IN ('pending', 'confirmed') THEN
      RETURN NEW;
    END IF;
  END IF;

  v_board_number := NEW.board_number;
  v_player1 := NEW.player1_id;
  v_player2 := NEW.player2_id;
  v_start := NEW.scheduled_at;
  v_finish := NEW.scheduled_at + make_interval(mins => NEW.duration_minutes);

  IF EXISTS (
    SELECT 1 FROM public.challenges c
    WHERE c.status = 'pending'
      AND c.proposed_board_number IS NOT NULL
      AND (
        c.proposed_board_number = v_board_number
        OR c.challenger_id IN (v_player1, v_player2)
        OR c.opponent_id IN (v_player1, v_player2)
      )
      AND tstzrange(
        c.proposed_at,
        c.proposed_at + make_interval(mins => c.proposed_duration_minutes), '[)'
      ) && tstzrange(v_start, v_finish, '[)')
  ) THEN
    RAISE EXCEPTION 'Dit bord of één van de spelers heeft al een openstaand Challenge-reservatievoorstel voor dit tijdstip.';
  END IF;

  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION public.v7103_guard_reservation_against_challenge_proposals()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS v7103_guard_reservation_request_challenge_conflict
  ON public.club_match_reservation_requests;
CREATE TRIGGER v7103_guard_reservation_request_challenge_conflict
BEFORE INSERT OR UPDATE ON public.club_match_reservation_requests
FOR EACH ROW
EXECUTE FUNCTION public.v7103_guard_reservation_against_challenge_proposals();

DROP TRIGGER IF EXISTS v7103_guard_booking_challenge_conflict
  ON public.club_match_board_bookings;
CREATE TRIGGER v7103_guard_booking_challenge_conflict
BEFORE INSERT OR UPDATE ON public.club_match_board_bookings
FOR EACH ROW
EXECUTE FUNCTION public.v7103_guard_reservation_against_challenge_proposals();

-- ============================================================================
-- 4. Controleer bij aanvaarding opnieuw of het voorgestelde slot nog vrij is.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.v7103_guard_challenge_calendar_accept()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_board_id uuid;
  v_finish_at timestamptz;
  v_local_date date;
  v_local_start time;
  v_latest_finish timestamptz;
  v_lock bigint;
BEGIN
  IF OLD.status IS DISTINCT FROM 'pending'
     OR NEW.status IS DISTINCT FROM 'accepted'
     OR NEW.proposed_board_number IS NULL THEN
    RETURN NEW;
  END IF;

  -- Synchroniseer met de standaard reservatie- en tabletflow.
  PERFORM pg_advisory_xact_lock(827364293::bigint);

  IF NEW.proposed_at IS NULL OR NEW.proposed_at <= now() THEN
    RAISE EXCEPTION 'Het voorgestelde Challenge-moment is intussen verstreken. Maak een nieuw voorstel.';
  END IF;

  SELECT d.id INTO v_board_id
  FROM public.dartboards d
  WHERE d.board_number = NEW.proposed_board_number AND d.active = true
  LIMIT 1;
  IF v_board_id IS NULL THEN
    RAISE EXCEPTION 'Het voorgestelde dartbord is niet langer actief.';
  END IF;

  v_finish_at := NEW.proposed_at + make_interval(mins => NEW.proposed_duration_minutes);
  v_local_date := (NEW.proposed_at AT TIME ZONE 'Europe/Brussels')::date;
  v_local_start := (NEW.proposed_at AT TIME ZONE 'Europe/Brussels')::time;
  v_latest_finish := CASE
    WHEN v_local_start < time '01:00'
      THEN (v_local_date::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels'
    ELSE ((v_local_date + 1)::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels'
  END;

  FOR v_lock IN
    SELECT lock_key
    FROM (VALUES
      (hashtextextended('board:' || NEW.proposed_board_number::text, 0)),
      (hashtextextended('player:' || NEW.challenger_id::text, 0)),
      (hashtextextended('player:' || NEW.opponent_id::text, 0))
    ) AS locks(lock_key)
    ORDER BY lock_key
  LOOP
    PERFORM pg_advisory_xact_lock(v_lock);
  END LOOP;

  IF (v_local_start >= time '01:00' AND v_local_start < time '08:00')
     OR v_local_start > time '23:00'
     OR v_finish_at > v_latest_finish THEN
    RAISE EXCEPTION 'Het voorgestelde uur valt buiten de toegestane openingstijden.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.board_blackouts b
    WHERE tstzrange(
      (b.match_date::timestamp + time '20:00') AT TIME ZONE 'Europe/Brussels',
      ((b.match_date + 1)::timestamp + time '01:00') AT TIME ZONE 'Europe/Brussels', '[)'
    ) && tstzrange(NEW.proposed_at, v_finish_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.club_match_board_bookings b
    WHERE (
      b.board_number = NEW.proposed_board_number
      OR b.player1_id IN (NEW.challenger_id, NEW.opponent_id)
      OR b.player2_id IN (NEW.challenger_id, NEW.opponent_id)
    )
    AND tstzrange(b.scheduled_at, b.scheduled_at + make_interval(mins => b.duration_minutes), '[)')
        && tstzrange(NEW.proposed_at, v_finish_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.club_match_reservation_requests q
    WHERE q.status IN ('pending', 'confirmed')
      AND (
        q.board_number = NEW.proposed_board_number
        OR q.player1_id IN (NEW.challenger_id, NEW.opponent_id)
        OR q.player2_id IN (NEW.challenger_id, NEW.opponent_id)
      )
      AND tstzrange(q.scheduled_at, q.scheduled_at + make_interval(mins => q.duration_minutes), '[)')
          && tstzrange(NEW.proposed_at, v_finish_at, '[)')
  ) OR EXISTS (
    SELECT 1 FROM public.challenges c
    WHERE c.id <> NEW.id
      AND c.status = 'pending'
      AND c.proposed_board_number IS NOT NULL
      AND (
        c.proposed_board_number = NEW.proposed_board_number
        OR c.challenger_id IN (NEW.challenger_id, NEW.opponent_id)
        OR c.opponent_id IN (NEW.challenger_id, NEW.opponent_id)
      )
      AND tstzrange(c.proposed_at, c.proposed_at + make_interval(mins => c.proposed_duration_minutes), '[)')
          && tstzrange(NEW.proposed_at, v_finish_at, '[)')
  ) THEN
    RAISE EXCEPTION 'Het bord of één van de spelers is intussen voor een ander moment gereserveerd of voorgesteld. De Challenge blijft openstaan.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.darts_matches busy
    WHERE busy.status IN (
      'awaiting_start_confirmation', 'in_progress', 'paused', 'awaiting_result_confirmation'
    )
    AND (
      busy.board_id = v_board_id
      OR busy.player1_id IN (NEW.challenger_id, NEW.opponent_id)
      OR busy.player2_id IN (NEW.challenger_id, NEW.opponent_id)
    )
  ) THEN
    RAISE EXCEPTION 'Eén van de spelers of dit dartbord is momenteel in gebruik op een tablet.';
  END IF;

  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION public.v7103_guard_challenge_calendar_accept()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS v7103_guard_challenge_calendar_accept ON public.challenges;
CREATE TRIGGER v7103_guard_challenge_calendar_accept
BEFORE UPDATE OF status ON public.challenges
FOR EACH ROW
WHEN (OLD.status = 'pending' AND NEW.status = 'accepted')
EXECUTE FUNCTION public.v7103_guard_challenge_calendar_accept();

-- ============================================================================
-- 5. Zodra een Challenge aanvaard is én de darts-match bestaat, maak de
--    definitieve boeking. Beide volgordes worden ondersteund:
--    eerst challenge-status wijzigen of eerst darts_match aanmaken.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.v7103_sync_accepted_challenge_booking()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_challenge_id uuid;
  v_challenge public.challenges%ROWTYPE;
  v_match public.darts_matches%ROWTYPE;
  v_created_by uuid;
BEGIN
  IF TG_TABLE_NAME = 'challenges' THEN
    v_challenge_id := NEW.id;
  ELSE
    v_challenge_id := NEW.challenge_id;
  END IF;

  IF v_challenge_id IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT * INTO v_challenge
  FROM public.challenges c
  WHERE c.id = v_challenge_id
    AND c.status = 'accepted'
    AND c.proposed_board_number IS NOT NULL
    AND c.proposed_at IS NOT NULL;
  IF NOT FOUND THEN
    RETURN NEW;
  END IF;

  SELECT * INTO v_match
  FROM public.darts_matches m
  WHERE m.challenge_id = v_challenge.id
    AND m.competition = 'challenge'
    AND m.status IN ('scheduled', 'postponed')
  ORDER BY m.created_at DESC, m.id
  LIMIT 1;
  IF NOT FOUND THEN
    -- De Challenge kan al aanvaard zijn terwijl de match in dezelfde RPC
    -- nog wordt aangemaakt. De trigger op darts_matches probeert opnieuw.
    RETURN NEW;
  END IF;

  SELECT cp.profile_id INTO v_created_by
  FROM public.club_players cp
  WHERE cp.id = v_challenge.challenger_id AND cp.active = true;
  IF v_created_by IS NULL THEN
    RAISE EXCEPTION 'Het spelersaccount van de uitdager is niet meer actief.';
  END IF;

  INSERT INTO public.club_match_board_bookings (
    board_number, match_id, player1_id, player2_id, competition,
    scheduled_at, duration_minutes, created_by
  ) VALUES (
    v_challenge.proposed_board_number, v_match.id,
    v_match.player1_id, v_match.player2_id, 'challenge',
    v_challenge.proposed_at, v_challenge.proposed_duration_minutes, v_created_by
  )
  ON CONFLICT (match_id) DO NOTHING;

  -- Een kalenderboeking is geen actieve tablet-lock: board_id blijft NULL.
  UPDATE public.darts_matches
  SET scheduled_at = v_challenge.proposed_at,
      updated_at = now(),
      revision = revision + 1
  WHERE id = v_match.id
    AND scheduled_at IS DISTINCT FROM v_challenge.proposed_at;

  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION public.v7103_sync_accepted_challenge_booking()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS v7103_sync_accepted_challenge_from_challenge ON public.challenges;
CREATE TRIGGER v7103_sync_accepted_challenge_from_challenge
AFTER UPDATE OF status ON public.challenges
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'accepted')
EXECUTE FUNCTION public.v7103_sync_accepted_challenge_booking();

DROP TRIGGER IF EXISTS v7103_sync_accepted_challenge_from_match ON public.darts_matches;
CREATE TRIGGER v7103_sync_accepted_challenge_from_match
AFTER INSERT OR UPDATE OF challenge_id ON public.darts_matches
FOR EACH ROW
WHEN (NEW.competition = 'challenge' AND NEW.challenge_id IS NOT NULL)
EXECUTE FUNCTION public.v7103_sync_accepted_challenge_booking();

-- ============================================================================
-- 6. Kalender-RPC: bestaande reservatieverzoeken plus nieuwe Challenge-
--    uitnodigingen met datum, bord en speelduur worden aan beide spelers getoond.
-- ============================================================================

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
      SELECT jsonb_agg(items.data ORDER BY items.sort_at, items.id)
      FROM (
        SELECT
          jsonb_build_object(
            'id', q.id,
            'request_type', 'reservation',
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
          ) AS data,
          q.scheduled_at AS sort_at,
          q.id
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

        UNION ALL

        SELECT
          jsonb_build_object(
            'id', c.id,
            'request_type', 'challenge',
            'match_id', NULL,
            'board_number', c.proposed_board_number,
            'player1_id', c.challenger_id,
            'player2_id', c.opponent_id,
            'player1_name', COALESCE(challenger.display_name, concat_ws(' ', challenger.first_name, challenger.last_name)),
            'player2_name', COALESCE(opponent.display_name, concat_ws(' ', opponent.first_name, opponent.last_name)),
            'proposer_player_id', c.challenger_id,
            'opponent_player_id', c.opponent_id,
            'proposer_name', COALESCE(challenger.display_name, concat_ws(' ', challenger.first_name, challenger.last_name)),
            'opponent_name', COALESCE(opponent.display_name, concat_ws(' ', opponent.first_name, opponent.last_name)),
            'competition', 'challenge',
            'scheduled_at', c.proposed_at,
            'duration_minutes', c.proposed_duration_minutes,
            'status', c.status,
            'created_at', c.created_at,
            'can_respond', (v_my_player = c.opponent_id),
            'can_cancel', (v_my_player = c.challenger_id),
            'starting_score', c.starting_score,
            'best_of', c.best_of
          ) AS data,
          c.proposed_at AS sort_at,
          c.id
        FROM public.challenges c
        JOIN public.club_players challenger ON challenger.id = c.challenger_id
        JOIN public.club_players opponent ON opponent.id = c.opponent_id
        WHERE c.status = 'pending'
          AND c.proposed_board_number IS NOT NULL
          AND c.proposed_at IS NOT NULL
          AND c.proposed_at + make_interval(mins => c.proposed_duration_minutes) > now()
          AND v_my_player IN (c.challenger_id, c.opponent_id)
          AND c.proposed_at < (((p_to + 1)::timestamp) AT TIME ZONE 'Europe/Brussels')
          AND c.proposed_at + make_interval(mins => c.proposed_duration_minutes)
              > (p_from::timestamp AT TIME ZONE 'Europe/Brussels')
      ) items
    ), '[]'::jsonb),
    'blackouts', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', b.id,
        'match_date', b.match_date,
        'club_name', b.club_name,
        'opponent_name', b.opponent_name,
        'division', b.division
      ) ORDER BY b.match_date, b.club_name)
      FROM public.board_blackouts b
      WHERE b.match_date BETWEEN p_from - 1 AND p_to
    ), '[]'::jsonb)
  ) INTO v_result;

  RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION public.app_get_board_calendar(date, date)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_board_calendar(date, date)
  TO authenticated;

-- Laat in de bestaande Challengehistoriek ook het bord en de duur zien.
CREATE OR REPLACE FUNCTION public.app_get_my_challenges(p_limit integer, p_offset integer)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Je moet ingelogd zijn.';
  END IF;
  IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 100 OR p_offset IS NULL OR p_offset < 0 THEN
    RAISE EXCEPTION 'Ongeldige paginering.';
  END IF;

  RETURN (
    SELECT jsonb_build_object(
      'challenges', COALESCE(
        jsonb_agg(to_jsonb(q) ORDER BY q.created_at DESC, q.id),
        '[]'::jsonb
      )
    )
    FROM (
      SELECT
        c.id,
        c.challenger_id,
        c.opponent_id,
        a.display_name AS challenger_name,
        b.display_name AS opponent_name,
        c.status,
        c.message,
        c.best_of,
        c.starting_score,
        c.double_out,
        c.proposed_at,
        c.proposed_board_number,
        c.proposed_duration_minutes,
        c.scheduled_at,
        c.created_at
      FROM public.challenges c
      JOIN public.club_players a ON a.id = c.challenger_id
      JOIN public.club_players b ON b.id = c.opponent_id
      WHERE public.current_club_player() IN (c.challenger_id, c.opponent_id)
      ORDER BY c.created_at DESC, c.id
      LIMIT p_limit OFFSET p_offset
    ) q
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_my_challenges(integer, integer)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_my_challenges(integer, integer)
  TO authenticated;

-- Alleen spelers met een gekoppeld appaccount kunnen een Challenge ontvangen.
CREATE OR REPLACE FUNCTION public.app_get_club_players()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Je moet ingelogd zijn.';
  END IF;

  RETURN (
    SELECT jsonb_build_object(
      'players', COALESCE(
        jsonb_agg(
          jsonb_build_object(
            'player_id', c.id,
            'player_name', c.display_name,
            'avatar_url', p.avatar_url
          ) ORDER BY c.display_name, c.id
        ),
        '[]'::jsonb
      )
    )
    FROM public.club_players c
    LEFT JOIN public.profiles p ON p.id = c.profile_id
    WHERE c.active = true
      AND c.profile_id IS NOT NULL
      AND c.id <> public.current_club_player()
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_club_players()
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_club_players()
  TO authenticated;

COMMIT;
NOTIFY pgrst, 'reload schema';
