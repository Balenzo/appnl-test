-- Bal Enzo Darts V7.10.21
-- Start- en resultaat-PIN's worden per wedstrijd in één database-transactie bevestigd.
-- Dit voorkomt dat de tweede speler op een intussen gewijzigde wedstrijdrevisie botst.

BEGIN;

CREATE OR REPLACE FUNCTION public.confirm_board_match_start_pair(
  p_device_token text,
  p_match_id uuid,
  p_player1_pin text,
  p_player2_pin text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_device_id uuid;
  v_revision integer;
  v_first jsonb;
  v_second jsonb;
  v_state jsonb;
BEGIN
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  v_device_id := public.verify_board_device(p_device_token);

  SELECT m.revision INTO v_revision
  FROM public.darts_matches m
  WHERE m.id = p_match_id
    AND m.device_id = v_device_id
    AND m.status = 'awaiting_start_confirmation'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Deze wedstrijd wacht niet meer op startbevestiging. Ververs het scorebord.';
  END IF;

  v_first := public.confirm_match_start(
    p_device_token, p_match_id, 1, p_player1_pin, v_revision
  );
  IF v_first ? 'success' AND v_first->>'success' = 'false' THEN
    RETURN v_first;
  END IF;

  SELECT m.revision INTO v_revision
  FROM public.darts_matches m
  WHERE m.id = p_match_id AND m.device_id = v_device_id
  FOR UPDATE;

  v_second := public.confirm_match_start(
    p_device_token, p_match_id, 2, p_player2_pin, v_revision
  );
  IF v_second ? 'success' AND v_second->>'success' = 'false' THEN
    RETURN v_second;
  END IF;

  v_state := public.get_board_match_state(p_device_token, p_match_id);
  SELECT m.revision INTO v_revision
  FROM public.darts_matches m
  WHERE m.id = p_match_id AND m.device_id = v_device_id;

  RETURN jsonb_build_object(
    'success', true,
    'status', coalesce(v_second->>'status', 'in_progress'),
    'revision', v_revision,
    'match_state', v_state,
    'confirmations', jsonb_build_array(v_first, v_second)
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.confirm_board_match_start_pair(text, uuid, text, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.confirm_board_match_start_pair(text, uuid, text, text)
  TO anon, authenticated;

CREATE OR REPLACE FUNCTION public.confirm_board_match_result_pair(
  p_device_token text,
  p_match_id uuid,
  p_player1_pin text,
  p_player2_pin text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_device_id uuid;
  v_revision integer;
  v_first jsonb;
  v_second jsonb;
  v_state jsonb;
  v_final jsonb;
BEGIN
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  v_device_id := public.verify_board_device(p_device_token);

  SELECT m.revision INTO v_revision
  FROM public.darts_matches m
  WHERE m.id = p_match_id
    AND m.device_id = v_device_id
    AND m.status = 'awaiting_result_confirmation'
    AND m.result_processed = false
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Deze wedstrijd wacht niet meer op resultaatbevestiging. Ververs het scorebord.';
  END IF;

  v_first := public.confirm_match_result(
    p_device_token, p_match_id, 1, p_player1_pin, v_revision
  );
  IF v_first ? 'success' AND v_first->>'success' = 'false' THEN
    RETURN v_first;
  END IF;

  SELECT m.revision INTO v_revision
  FROM public.darts_matches m
  WHERE m.id = p_match_id AND m.device_id = v_device_id
  FOR UPDATE;

  v_second := public.confirm_match_result(
    p_device_token, p_match_id, 2, p_player2_pin, v_revision
  );
  IF v_second ? 'success' AND v_second->>'success' = 'false' THEN
    RETURN v_second;
  END IF;

  -- Bewaar de definitieve score- en gemiddeldegegevens vóór het vrijgeven van het bord.
  v_state := public.get_board_match_state(p_device_token, p_match_id);

  SELECT m.revision INTO v_revision
  FROM public.darts_matches m
  WHERE m.id = p_match_id AND m.device_id = v_device_id
  FOR UPDATE;

  v_final := public.finalize_board_match(p_device_token, p_match_id, v_revision);
  IF v_final ? 'success' AND v_final->>'success' = 'false' THEN
    RETURN v_final;
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'status', 'completed',
    'revision', v_revision,
    'match_state', v_state,
    'finalization', v_final,
    'confirmations', jsonb_build_array(v_first, v_second)
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.confirm_board_match_result_pair(text, uuid, text, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.confirm_board_match_result_pair(text, uuid, text, text)
  TO anon, authenticated;

NOTIFY pgrst, 'reload schema';
COMMIT;
