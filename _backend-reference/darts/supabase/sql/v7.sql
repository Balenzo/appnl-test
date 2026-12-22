BEGIN;

-- Keep profile edits and the security-definer ADO link RPC, while protecting roles.
REVOKE UPDATE ON public.profiles FROM PUBLIC, anon, authenticated;
REVOKE UPDATE (id, role, ado_player_id, created_at) ON public.profiles FROM PUBLIC, anon, authenticated;
GRANT UPDATE (first_name, last_name, display_name, avatar_url) ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.v7_activate_dartboard(p_code text, p_device_name text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(), false) THEN
    RAISE EXCEPTION 'Log in als beheerder om een tablet te registreren.';
  END IF;
  RETURN public.activate_dartboard(p_code, p_device_name);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.activate_dartboard(text,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.v7_activate_dartboard(text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.v7_activate_dartboard(text,text) TO authenticated;

-- Internal PIN helpers must be reachable only through the rate-limited workflows.
REVOKE EXECUTE ON FUNCTION public.tablet_admin_login_internal(text,uuid,text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.verify_player_pin(uuid,text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.verify_board_player_pin(uuid,uuid,text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.check_board_pin_limit(uuid,text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.register_board_pin_failure(uuid,text) FROM PUBLIC, anon, authenticated;

-- Only registered device tokens are accepted by these existing scoreboard functions.
GRANT EXECUTE ON FUNCTION public.app_get_tablet_home(text),
 public.get_board_match_state(text,uuid),public.get_match_result_confirmation(text,uuid),
 public.get_tablet_admins(text),public.tablet_admin_login(text,uuid,text),public.tablet_admin_logout(text,text),
 public.create_practice_match(text,uuid,uuid,text,text,integer,integer,boolean,integer,boolean),
 public.reserve_board_match(text,uuid),public.release_board_match(text,uuid),
 public.set_match_starting_side(text,uuid,integer),public.confirm_match_start(text,uuid,integer,text,integer),
 public.confirm_match_result(text,uuid,integer,text,integer),public.finalize_board_match(text,uuid,integer),
 public.submit_darts_score(text,uuid,integer,integer,uuid,integer,integer,boolean,boolean),
 public.set_board_match_paused(text,uuid,boolean,integer),public.undo_darts_score(text,uuid,integer),
 public.dispute_board_match(text,uuid,integer,text,text,integer) TO anon, authenticated;

CREATE OR REPLACE FUNCTION public.v7_list_board_devices()
RETURNS TABLE(id uuid, board_id uuid, device_name text, active boolean, last_seen_at timestamptz)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF NOT coalesce(public.is_darts_admin(), false) THEN RAISE EXCEPTION 'Geen beheerdersrechten.'; END IF;
  RETURN QUERY SELECT d.id,d.board_id,d.device_name,d.active AND d.revoked_at IS NULL,d.last_seen_at
    FROM public.dartboard_devices d ORDER BY d.active DESC, d.registered_at DESC;
END;
$$;
REVOKE ALL ON FUNCTION public.v7_list_board_devices() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.v7_list_board_devices() TO authenticated;

CREATE OR REPLACE FUNCTION public.v7_cancel_practice(p_device_token text, p_match_id uuid, p_expected_revision integer)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  device uuid;
BEGIN
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  device := public.verify_board_device(p_device_token);
  UPDATE public.darts_matches SET
    status='cancelled', board_id=NULL, device_id=NULL, revision=revision+1, updated_at=now(), last_activity_at=now()
  WHERE id=p_match_id AND device_id=device AND revision=p_expected_revision AND competition='practice'
    AND status IN ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation')
    AND NOT result_processed;
  IF NOT FOUND THEN RAISE EXCEPTION 'Training is niet meer beschikbaar. Ververs het scorebord.'; END IF;
  UPDATE public.darts_legs SET status='cancelled' WHERE match_id=p_match_id AND status='in_progress';
  UPDATE public.match_confirmations SET invalidated_at=now() WHERE match_id=p_match_id AND invalidated_at IS NULL;
  RETURN jsonb_build_object('success',true);
END;
$$;
REVOKE ALL ON FUNCTION public.v7_cancel_practice(text,uuid,integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.v7_cancel_practice(text,uuid,integer) TO anon, authenticated;

COMMIT;
NOTIFY pgrst, 'reload schema';
