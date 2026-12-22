-- Bal Enzo Darts V7.10.24
-- Een Challenge Match kan tijdelijk van het dartbord worden losgekoppeld.
-- De legs en scores blijven in darts_matches / darts_legs bewaard.
-- Hervatten reserveert het bord opnieuw en vraagt beide spelers opnieuw om hun PIN.

BEGIN;

CREATE TABLE IF NOT EXISTS public.dartboard_suspended_challenges (
  match_id uuid PRIMARY KEY,
  board_id uuid NOT NULL,
  device_id uuid NOT NULL,
  suspended_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_dartboard_suspended_challenges_board_time
  ON public.dartboard_suspended_challenges (board_id, suspended_at DESC);

ALTER TABLE public.dartboard_suspended_challenges ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.dartboard_suspended_challenges FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.suspend_board_challenge(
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
  v_board_id uuid;
BEGIN
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  v_device_id := public.verify_board_device(p_device_token);

  SELECT m.board_id
    INTO v_board_id
  FROM public.darts_matches m
  WHERE m.id = p_match_id
    AND m.device_id = v_device_id
    AND m.competition = 'challenge'
    AND m.status IN ('awaiting_start_confirmation', 'in_progress', 'paused')
    AND m.result_processed = false
    AND m.revision = p_expected_revision
    AND m.board_id IS NOT NULL
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Deze actieve Challenge kan niet worden onderbroken. Ververs het scorebord en probeer opnieuw.';
  END IF;

  INSERT INTO public.dartboard_suspended_challenges (match_id, board_id, device_id, suspended_at)
  VALUES (p_match_id, v_board_id, v_device_id, now())
  ON CONFLICT (match_id) DO UPDATE
    SET board_id = EXCLUDED.board_id,
        device_id = EXCLUDED.device_id,
        suspended_at = now();

  UPDATE public.darts_matches
  SET status = 'paused',
      board_id = NULL,
      device_id = NULL,
      revision = revision + 1,
      updated_at = now(),
      last_activity_at = now()
  WHERE id = p_match_id
    AND device_id = v_device_id
    AND revision = p_expected_revision;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'De Challenge is intussen gewijzigd. Ververs het scorebord en probeer opnieuw.';
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'status', 'paused',
    'match_id', p_match_id,
    'board_released', true
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.list_suspended_board_challenges(
  p_device_token text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_device_id uuid;
  v_board_id uuid;
  v_matches jsonb;
BEGIN
  v_device_id := public.verify_board_device(p_device_token);

  SELECT d.board_id
    INTO v_board_id
  FROM public.dartboard_devices d
  WHERE d.id = v_device_id
    AND d.active = true
    AND d.revoked_at IS NULL;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Deze tablet is niet geregistreerd.';
  END IF;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'match_id', m.id,
        'competition', m.competition,
        'player1_name', m.player1_name,
        'player2_name', m.player2_name,
        'starting_score', m.starting_score,
        'best_of', m.best_of,
        'player1_legs', m.player1_legs,
        'player2_legs', m.player2_legs,
        'suspended_at', s.suspended_at,
        'status', m.status
      ) ORDER BY s.suspended_at DESC
    ),
    '[]'::jsonb
  )
  INTO v_matches
  FROM public.dartboard_suspended_challenges s
  JOIN public.darts_matches m ON m.id = s.match_id
  WHERE s.board_id = v_board_id
    AND m.competition = 'challenge'
    AND m.status = 'paused'
    AND m.result_processed = false;

  RETURN jsonb_build_object('success', true, 'matches', v_matches);
END;
$function$;

CREATE OR REPLACE FUNCTION public.resume_suspended_board_challenge(
  p_device_token text,
  p_match_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_device_id uuid;
  v_board_id uuid;
  v_match_id uuid;
BEGIN
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  v_device_id := public.verify_board_device(p_device_token);

  SELECT d.board_id
    INTO v_board_id
  FROM public.dartboard_devices d
  WHERE d.id = v_device_id
    AND d.active = true
    AND d.revoked_at IS NULL;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Deze tablet is niet geregistreerd.';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.darts_matches busy
    WHERE busy.board_id = v_board_id
      AND busy.id <> p_match_id
      AND busy.status IN (
        'awaiting_start_confirmation',
        'in_progress',
        'paused',
        'awaiting_result_confirmation'
      )
  ) THEN
    RAISE EXCEPTION 'Dit dartbord is al bezet. Beëindig of onderbreek eerst de andere wedstrijd.';
  END IF;

  SELECT m.id
    INTO v_match_id
  FROM public.dartboard_suspended_challenges s
  JOIN public.darts_matches m ON m.id = s.match_id
  WHERE s.match_id = p_match_id
    AND s.board_id = v_board_id
    AND m.competition = 'challenge'
    AND m.status = 'paused'
    AND m.result_processed = false
  FOR UPDATE OF m, s;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Deze onderbroken Challenge is niet meer beschikbaar op dit dartbord.';
  END IF;

  UPDATE public.match_confirmations
  SET invalidated_at = now()
  WHERE match_id = p_match_id
    AND invalidated_at IS NULL;

  UPDATE public.darts_matches
  SET board_id = v_board_id,
      device_id = v_device_id,
      status = 'awaiting_start_confirmation',
      revision = revision + 1,
      updated_at = now(),
      last_activity_at = now()
  WHERE id = p_match_id
    AND status = 'paused'
    AND result_processed = false;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'De Challenge kon niet opnieuw aan dit dartbord worden gekoppeld.';
  END IF;

  DELETE FROM public.dartboard_suspended_challenges
  WHERE match_id = p_match_id;

  RETURN jsonb_build_object(
    'success', true,
    'match_id', p_match_id,
    'status', 'awaiting_start_confirmation',
    'pin_confirmation_required', true
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.suspend_board_challenge(text, uuid, integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.list_suspended_board_challenges(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.resume_suspended_board_challenge(text, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.suspend_board_challenge(text, uuid, integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.list_suspended_board_challenges(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.resume_suspended_board_challenge(text, uuid) TO anon, authenticated;

NOTIFY pgrst, 'reload schema';
COMMIT;
