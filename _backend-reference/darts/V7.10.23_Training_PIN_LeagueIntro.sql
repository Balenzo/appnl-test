-- Bal Enzo Darts V7.10.23
-- Werkende individuele training, PIN-status voor scoreborden en League-uitleg per gebruiker.
-- Uitvoeren in Supabase SQL Editor na V7.10.22.

BEGIN;

-- ---------------------------------------------------------------------------
-- Trainingstabellen (idempotent; veilig bij reeds bestaande tabellen).
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.dart_training_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id uuid NOT NULL REFERENCES public.club_players(id),
  device_id uuid NOT NULL REFERENCES public.dartboard_devices(id),
  exercise_type text NOT NULL CHECK (exercise_type IN ('scoring','doubles','checkouts','bullseye')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','completed','cancelled')),
  started_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.dart_training_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id uuid NOT NULL REFERENCES public.dart_training_sessions(id) ON DELETE CASCADE,
  target text NOT NULL,
  darts_attempted integer NOT NULL CHECK (darts_attempted BETWEEN 1 AND 3),
  hits integer NOT NULL CHECK (hits BETWEEN 0 AND 3),
  darts_used integer CHECK (darts_used BETWEEN 1 AND 3),
  success boolean,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS dart_training_sessions_player_idx
  ON public.dart_training_sessions(player_id, exercise_type, started_at DESC);
CREATE INDEX IF NOT EXISTS dart_training_attempts_session_idx
  ON public.dart_training_attempts(session_id, created_at);

ALTER TABLE public.dart_training_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.dart_training_attempts ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.dart_training_sessions FROM anon, authenticated;
REVOKE ALL ON public.dart_training_attempts FROM anon, authenticated;

-- ---------------------------------------------------------------------------
-- Scorebord-roster: alle actieve clubspelers met app-account + expliciete PIN-status.
-- De device-token is de autorisatie; er worden geen e-mailadressen of andere PII teruggegeven.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_board_players_with_pin(p_device_token text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_device_id uuid;
BEGIN
  v_device_id := public.verify_board_device(p_device_token);
  IF v_device_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.dartboard_devices d
    WHERE d.id = v_device_id AND d.active = true AND d.revoked_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Dartbord niet beschikbaar.';
  END IF;

  RETURN (
    SELECT jsonb_build_object(
      'players', COALESCE(jsonb_agg(jsonb_build_object(
        'player_id', cp.id,
        'id', cp.id,
        'player_name', cp.display_name,
        'display_name', cp.display_name,
        'available', true,
        'has_pin', EXISTS (
          SELECT 1 FROM public.player_pins pp WHERE pp.player_id = cp.id
        )
      ) ORDER BY cp.display_name, cp.id), '[]'::jsonb)
    )
    FROM public.club_players cp
    WHERE cp.active = true
      AND cp.deleted_at IS NULL
      AND cp.profile_id IS NOT NULL
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.get_board_players_with_pin(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_board_players_with_pin(text) TO anon, authenticated;

-- Challenge-keuzelijst toont ook spelers zonder PIN. De PIN is pas vereist bij de start.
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
      'players', COALESCE(jsonb_agg(jsonb_build_object(
        'player_id', cp.id,
        'player_name', cp.display_name,
        'has_pin', EXISTS (
          SELECT 1 FROM public.player_pins pp WHERE pp.player_id = cp.id
        )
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

-- ---------------------------------------------------------------------------
-- Start/registratie/afronding van individuele trainingssessies.
-- Eén sessie hoort bij exact één speler en één oefentype.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.start_dart_training(
  p_device_token text,
  p_player_id uuid,
  p_pin text,
  p_exercise_type text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_device_id uuid;
  v_verification jsonb;
  v_session_id uuid;
  v_player_name text;
  v_existing public.dart_training_sessions%rowtype;
  v_rounds integer;
  v_hits integer;
  v_darts integer;
  v_success integer;
BEGIN
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  v_device_id := public.verify_board_device(p_device_token);
  IF p_exercise_type NOT IN ('scoring','doubles','checkouts','bullseye') THEN
    RAISE EXCEPTION 'Onbekende trainingsoefening.';
  END IF;
  SELECT display_name INTO v_player_name
  FROM public.club_players
  WHERE id = p_player_id AND active = true AND deleted_at IS NULL AND profile_id IS NOT NULL;
  IF v_player_name IS NULL THEN RAISE EXCEPTION 'Speler niet beschikbaar.'; END IF;

  IF EXISTS (
    SELECT 1 FROM public.darts_matches
    WHERE board_id = (SELECT board_id FROM public.dartboard_devices WHERE id = v_device_id)
      AND status IN ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation')
  ) THEN RAISE EXCEPTION 'Dit dartbord is momenteel bezet door een wedstrijd.'; END IF;

  IF EXISTS (
    SELECT 1 FROM public.darts_matches
    WHERE status IN ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation')
      AND p_player_id IN (player1_id, player2_id)
  ) THEN RAISE EXCEPTION 'Deze speler speelt momenteel een wedstrijd.'; END IF;

  SELECT * INTO v_existing
  FROM public.dart_training_sessions
  WHERE device_id = v_device_id AND status = 'active'
  FOR UPDATE;
  IF FOUND AND (v_existing.player_id <> p_player_id OR v_existing.exercise_type <> p_exercise_type) THEN
    RAISE EXCEPTION 'Er staat nog een andere training open op dit dartbord. Rond die eerst af.';
  END IF;

  v_verification := public.verify_board_player_pin(v_device_id, p_player_id, p_pin);
  IF NOT COALESCE((v_verification->>'success')::boolean, false) THEN
    RETURN v_verification;
  END IF;

  IF v_existing.id IS NOT NULL THEN
    SELECT count(*), COALESCE(sum(hits),0), COALESCE(sum(darts_attempted),0),
           count(*) FILTER (WHERE success = true)
      INTO v_rounds, v_hits, v_darts, v_success
    FROM public.dart_training_attempts
    WHERE session_id = v_existing.id;
    RETURN jsonb_build_object(
      'success',true,'session_id',v_existing.id,'player_id',p_player_id,
      'player_name',v_player_name,'exercise_type',p_exercise_type,
      'rounds',v_rounds,'hits',v_hits,'darts_attempted',v_darts,
      'successful_checkouts',v_success,'resumed',true
    );
  END IF;

  INSERT INTO public.dart_training_sessions(player_id,device_id,exercise_type)
  VALUES(p_player_id,v_device_id,p_exercise_type)
  RETURNING id INTO v_session_id;
  RETURN jsonb_build_object(
    'success',true,'session_id',v_session_id,'player_id',p_player_id,
    'player_name',v_player_name,'exercise_type',p_exercise_type,
    'rounds',0,'hits',0,'darts_attempted',0,'successful_checkouts',0,'resumed',false
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.start_dart_training(text,uuid,text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.start_dart_training(text,uuid,text,text) TO anon, authenticated;

CREATE OR REPLACE FUNCTION public.record_dart_training_attempt(
  p_device_token text,
  p_session_id uuid,
  p_target text,
  p_darts_attempted integer DEFAULT 3,
  p_hits integer DEFAULT 0,
  p_darts_used integer DEFAULT NULL,
  p_success boolean DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_device_id uuid;
  v_session public.dart_training_sessions%rowtype;
  v_attempt_id uuid;
  v_attempts integer;
  v_hits integer;
BEGIN
  v_device_id := public.verify_board_device(p_device_token);
  SELECT * INTO v_session
  FROM public.dart_training_sessions
  WHERE id = p_session_id AND device_id = v_device_id AND status = 'active'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Trainingsessie niet actief op dit dartbord.'; END IF;
  IF p_darts_attempted NOT BETWEEN 1 AND 3 OR p_hits NOT BETWEEN 0 AND p_darts_attempted THEN
    RAISE EXCEPTION 'Ongeldig aantal darts of treffers.';
  END IF;
  IF v_session.exercise_type = 'scoring' AND p_target NOT IN ('20','19','18') THEN
    RAISE EXCEPTION 'Kies 20, 19 of 18.';
  END IF;
  IF v_session.exercise_type = 'doubles' AND p_target !~ '^D([1-9]|1[0-9]|20)$' THEN
    RAISE EXCEPTION 'Kies een dubbel van D1 tot D20.';
  END IF;
  IF v_session.exercise_type = 'bullseye' AND p_target NOT IN ('25','50') THEN
    RAISE EXCEPTION 'Kies 25 of 50.';
  END IF;
  IF v_session.exercise_type = 'checkouts' THEN
    IF p_target !~ '^(4[1-9]|[5-9][0-9]|1[0-6][0-9]|170)$' OR p_darts_attempted <> 1 OR p_hits NOT IN (0,1) THEN
      RAISE EXCEPTION 'Ongeldige checkoutregistratie.';
    END IF;
    IF p_hits = 1 AND p_darts_used NOT BETWEEN 1 AND 3 THEN
      RAISE EXCEPTION 'Geef aan hoeveel darts je nodig had.';
    END IF;
    IF p_hits = 0 THEN p_darts_used := NULL; END IF;
  ELSE
    p_darts_used := NULL;
    p_success := NULL;
  END IF;

  INSERT INTO public.dart_training_attempts(session_id,target,darts_attempted,hits,darts_used,success)
  VALUES(p_session_id,p_target,p_darts_attempted,p_hits,p_darts_used,
    CASE WHEN v_session.exercise_type = 'checkouts' THEN p_hits = 1 ELSE NULL END)
  RETURNING id INTO v_attempt_id;
  SELECT count(*),COALESCE(sum(hits),0) INTO v_attempts,v_hits
  FROM public.dart_training_attempts WHERE session_id = p_session_id;
  RETURN jsonb_build_object('success',true,'attempt_id',v_attempt_id,'rounds',v_attempts,'hits',v_hits);
END;
$function$;
REVOKE ALL ON FUNCTION public.record_dart_training_attempt(text,uuid,text,integer,integer,integer,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.record_dart_training_attempt(text,uuid,text,integer,integer,integer,boolean) TO anon, authenticated;

CREATE OR REPLACE FUNCTION public.finish_dart_training(
  p_device_token text,
  p_session_id uuid,
  p_cancel boolean DEFAULT false
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_device_id uuid;
  v_session public.dart_training_sessions%rowtype;
  v_rounds integer;
  v_darts integer;
  v_hits integer;
  v_success integer;
BEGIN
  v_device_id := public.verify_board_device(p_device_token);
  SELECT * INTO v_session
  FROM public.dart_training_sessions
  WHERE id = p_session_id AND device_id = v_device_id AND status = 'active'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Trainingsessie niet actief.'; END IF;

  SELECT count(*),COALESCE(sum(darts_attempted),0),COALESCE(sum(hits),0),
         count(*) FILTER (WHERE success = true)
    INTO v_rounds,v_darts,v_hits,v_success
  FROM public.dart_training_attempts
  WHERE session_id = p_session_id;

  UPDATE public.dart_training_sessions
  SET status = CASE WHEN p_cancel THEN 'cancelled' ELSE 'completed' END,
      completed_at = now()
  WHERE id = p_session_id;

  RETURN jsonb_build_object(
    'success',true,'session_id',p_session_id,'exercise_type',v_session.exercise_type,
    'rounds',v_rounds,'darts_attempted',v_darts,'hits',v_hits,
    'hit_percentage',CASE WHEN v_darts=0 THEN 0 ELSE round(100.0*v_hits/v_darts,2) END,
    'successful_checkouts',v_success
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.finish_dart_training(text,uuid,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.finish_dart_training(text,uuid,boolean) TO anon, authenticated;

-- Persoonlijke trainingsstatistieken en detailweergave.
CREATE OR REPLACE FUNCTION public.app_get_my_training_statistics()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_player_id uuid;
  v_result jsonb;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  v_player_id := public.current_club_player();
  IF v_player_id IS NULL THEN RETURN jsonb_build_object('success',true,'exercises','[]'::jsonb); END IF;
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'exercise_type',q.exercise_type,'sessions',q.sessions,'rounds',q.rounds,
    'darts_attempted',q.darts_attempted,'hits',q.hits,
    'hit_percentage',CASE WHEN q.darts_attempted=0 THEN 0 ELSE round(100.0*q.hits/q.darts_attempted,2) END,
    'successful_checkouts',q.successful_checkouts,'last_session',q.last_session
  ) ORDER BY q.exercise_type),'[]'::jsonb) INTO v_result
  FROM (
    SELECT s.exercise_type,count(DISTINCT s.id)::integer sessions,count(a.id)::integer rounds,
      COALESCE(sum(a.darts_attempted),0)::integer darts_attempted,
      COALESCE(sum(a.hits),0)::integer hits,
      count(*) FILTER (WHERE a.success=true)::integer successful_checkouts,
      max(s.completed_at) last_session
    FROM public.dart_training_sessions s
    LEFT JOIN public.dart_training_attempts a ON a.session_id=s.id
    WHERE s.player_id=v_player_id AND s.status='completed'
    GROUP BY s.exercise_type
  ) q;
  RETURN jsonb_build_object('success',true,'exercises',v_result);
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_my_training_statistics() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_get_my_training_statistics() TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_my_training_exercise_detail(p_exercise_type text)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_player_id uuid;
  v_targets jsonb;
  v_sessions jsonb;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  IF p_exercise_type NOT IN ('scoring','doubles','checkouts','bullseye') THEN
    RAISE EXCEPTION 'Ongeldige trainingsoefening.';
  END IF;
  v_player_id := public.current_club_player();
  IF v_player_id IS NULL THEN RAISE EXCEPTION 'Geen gekoppeld spelersprofiel gevonden.'; END IF;

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'target',q.target,'rounds',q.rounds,'darts_attempted',q.darts_attempted,
    'hits',q.hits,'hit_percentage',CASE WHEN q.darts_attempted=0 THEN 0 ELSE round(100.0*q.hits/q.darts_attempted,2) END,
    'successful_checkouts',q.successful_checkouts
  ) ORDER BY q.target),'[]'::jsonb) INTO v_targets
  FROM (
    SELECT a.target,count(*)::integer rounds,COALESCE(sum(a.darts_attempted),0)::integer darts_attempted,
      COALESCE(sum(a.hits),0)::integer hits,count(*) FILTER (WHERE a.success=true)::integer successful_checkouts
    FROM public.dart_training_sessions s
    JOIN public.dart_training_attempts a ON a.session_id=s.id
    WHERE s.player_id=v_player_id AND s.exercise_type=p_exercise_type AND s.status='completed'
    GROUP BY a.target
  ) q;

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'completed_at',q.completed_at,'rounds',q.rounds,'darts_attempted',q.darts_attempted,
    'hits',q.hits,'hit_percentage',CASE WHEN q.darts_attempted=0 THEN 0 ELSE round(100.0*q.hits/q.darts_attempted,2) END,
    'successful_checkouts',q.successful_checkouts
  ) ORDER BY q.completed_at DESC),'[]'::jsonb) INTO v_sessions
  FROM (
    SELECT s.id,s.completed_at,count(a.id)::integer rounds,
      COALESCE(sum(a.darts_attempted),0)::integer darts_attempted,
      COALESCE(sum(a.hits),0)::integer hits,
      count(*) FILTER (WHERE a.success=true)::integer successful_checkouts
    FROM public.dart_training_sessions s
    LEFT JOIN public.dart_training_attempts a ON a.session_id=s.id
    WHERE s.player_id=v_player_id AND s.exercise_type=p_exercise_type AND s.status='completed'
    GROUP BY s.id,s.completed_at ORDER BY s.completed_at DESC LIMIT 30
  ) q;

  RETURN jsonb_build_object('success',true,'exercise_type',p_exercise_type,'targets',v_targets,'sessions',v_sessions);
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_my_training_exercise_detail(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_get_my_training_exercise_detail(text) TO authenticated;

-- ---------------------------------------------------------------------------
-- League-uitleg: automatisch tonen bij de eerste vijf bezoeken per app-account.
-- Daarna verschijnt enkel de handmatige knop 'Uitleg opnieuw bekijken'.
-- ---------------------------------------------------------------------------
ALTER TABLE public.player_onboarding
  ADD COLUMN IF NOT EXISTS league_intro_count integer NOT NULL DEFAULT 0;

CREATE OR REPLACE FUNCTION public.app_register_league_intro_view()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_count integer;
BEGIN
  IF auth.uid() IS NULL THEN RETURN 0; END IF;
  INSERT INTO public.player_onboarding(user_id,league_intro_count)
  VALUES(auth.uid(),1)
  ON CONFLICT (user_id) DO UPDATE
    SET league_intro_count = LEAST(COALESCE(public.player_onboarding.league_intro_count,0)+1,6)
  RETURNING league_intro_count INTO v_count;
  RETURN v_count;
END;
$function$;
REVOKE ALL ON FUNCTION public.app_register_league_intro_view() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_register_league_intro_view() TO authenticated;

NOTIFY pgrst, 'reload schema';
COMMIT;
