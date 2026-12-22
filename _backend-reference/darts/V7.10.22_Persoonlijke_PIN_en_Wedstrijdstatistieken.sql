-- Bal Enzo Darts V7.10.22
-- Persoonlijke scorebord-PIN kan vanuit Mijn profiel ingesteld worden, ook zonder clubprofiel.
-- Wanneer een account wel aan een clubspeler is gekoppeld, wordt dezelfde gehashte PIN
-- gesynchroniseerd naar beide speler-ID's zodat Challenge-, Ladder- en League-bevestigingen werken.
BEGIN;

CREATE OR REPLACE FUNCTION public.app_set_my_league_pin(p_pin text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_player uuid;
  v_club_player uuid;
  v_hash text;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Niet ingelogd.'; END IF;
  IF p_pin IS NULL OR p_pin !~ '^[0-9]{4}$' THEN
    RAISE EXCEPTION 'De pincode moet uit vier cijfers bestaan.';
  END IF;

  PERFORM pg_advisory_xact_lock(827364293::bigint);
  v_player := public.v711_ensure_league_player(auth.uid());
  v_hash := extensions.crypt(p_pin, extensions.gen_salt('bf', 12));

  INSERT INTO public.player_pins(player_id,pin_hash,failed_attempts,locked_until,must_change_pin,updated_at)
  VALUES(v_player,v_hash,0,NULL,false,now())
  ON CONFLICT(player_id) DO UPDATE SET
    pin_hash=EXCLUDED.pin_hash,
    failed_attempts=0,
    locked_until=NULL,
    must_change_pin=false,
    pin_version=public.player_pins.pin_version+1,
    updated_at=now();

  -- Een account kan de PIN ook zonder clubprofiel instellen. Als er wel een
  -- gekoppelde actieve clubspeler bestaat, krijgt die dezelfde hash voor
  -- Challenge- en Ladderwedstrijden die nog de club_players-ID gebruiken.
  SELECT cp.id INTO v_club_player
  FROM public.club_players cp
  WHERE cp.profile_id=auth.uid()
    AND cp.active=true
    AND cp.deleted_at IS NULL
  ORDER BY cp.created_at ASC
  LIMIT 1;

  IF v_club_player IS NOT NULL AND v_club_player<>v_player THEN
    INSERT INTO public.player_pins(player_id,pin_hash,failed_attempts,locked_until,must_change_pin,updated_at)
    VALUES(v_club_player,v_hash,0,NULL,false,now())
    ON CONFLICT(player_id) DO UPDATE SET
      pin_hash=EXCLUDED.pin_hash,
      failed_attempts=0,
      locked_until=NULL,
      must_change_pin=false,
      pin_version=public.player_pins.pin_version+1,
      updated_at=now();

    UPDATE public.match_confirmations mc SET invalidated_at=now()
    WHERE mc.player_id=v_club_player AND mc.invalidated_at IS NULL
      AND EXISTS(SELECT 1 FROM public.darts_matches m WHERE m.id=mc.match_id
        AND m.status IN ('awaiting_start_confirmation','awaiting_result_confirmation'));
  END IF;

  UPDATE public.match_confirmations mc SET invalidated_at=now()
  WHERE mc.player_id=v_player AND mc.invalidated_at IS NULL
    AND EXISTS(SELECT 1 FROM public.darts_matches m WHERE m.id=mc.match_id
      AND m.status IN ('awaiting_start_confirmation','awaiting_result_confirmation'));

  RETURN jsonb_build_object('success',true,'has_pin',true,'club_pin_synced',v_club_player IS NOT NULL);
END;
$function$;

REVOKE ALL ON FUNCTION public.app_set_my_league_pin(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_set_my_league_pin(text) TO authenticated;

NOTIFY pgrst, 'reload schema';
COMMIT;
