BEGIN;

CREATE OR REPLACE FUNCTION public.app_get_signup_seasons(p_competition text)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=''
AS $$
DECLARE player uuid;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Log eerst in.'; END IF;
  IF p_competition IS DISTINCT FROM 'ladder' THEN
    RETURN jsonb_build_object('linked',false,'seasons','[]'::jsonb);
  END IF;
  SELECT id INTO player FROM public.club_players WHERE profile_id=auth.uid() AND active;
  RETURN jsonb_build_object('linked',player IS NOT NULL,'seasons',coalesce((
    SELECT jsonb_agg(jsonb_build_object(
      'id',s.id,'name',s.name,'status',s.status,'start_date',s.start_date,
      'enrolled',COALESCE(l.active,false),
      'can_join',c.enabled AND (s.end_date IS NULL OR s.end_date >= (now() AT TIME ZONE 'Europe/Brussels')::date)
    ) ORDER BY s.start_date,s.name)
    FROM public.competition_seasons s
    JOIN public.competition_settings c ON c.competition=s.competition
    LEFT JOIN public.ladder_entries l ON l.season_id=s.id AND l.player_id=player
    WHERE s.competition=p_competition AND s.status IN ('draft','active')
  ),'[]'::jsonb));
END;
$$;

CREATE OR REPLACE FUNCTION public.app_set_my_season_signup(p_season_id uuid,p_join boolean)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=''
AS $$
DECLARE
  player uuid;
  s public.competition_seasons%ROWTYPE;
  rank_position integer;
  cancelled_matches integer := 0;
BEGIN
  IF auth.uid() IS NULL OR p_join IS NULL THEN RAISE EXCEPTION 'Ongeldige aanvraag.'; END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  SELECT id INTO player FROM public.club_players WHERE profile_id=auth.uid() AND active;
  IF player IS NULL THEN RAISE EXCEPTION 'Je account is nog niet gekoppeld aan een actieve clubspeler.'; END IF;
  SELECT * INTO s FROM public.competition_seasons
  WHERE id=p_season_id AND status IN ('draft','active') AND competition IN ('ladder','league') FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Dit seizoen is gesloten.'; END IF;
  IF s.competition<>'ladder' THEN RAISE EXCEPTION 'Alleen beheerders kunnen League-inschrijvingen wijzigen.'; END IF;
  IF p_join AND ((s.end_date IS NOT NULL AND s.end_date < (now() AT TIME ZONE 'Europe/Brussels')::date)
    OR NOT EXISTS (SELECT 1 FROM public.competition_settings WHERE competition=s.competition AND enabled)) THEN
    RAISE EXCEPTION 'De inschrijvingen zijn gesloten.';
  END IF;

  IF NOT p_join THEN
    IF EXISTS (SELECT 1 FROM public.darts_matches WHERE season_id=s.id
       AND player IN (player1_id,player2_id)
       AND status IN ('awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation','disputed')) THEN
      RAISE EXCEPTION 'Rond eerst je lopende of betwiste wedstrijd af.';
    END IF;
    UPDATE public.darts_matches SET status='cancelled',revision=revision+1,updated_at=now()
    WHERE season_id=s.id AND player IN (player1_id,player2_id) AND status IN ('scheduled','postponed');
    GET DIAGNOSTICS cancelled_matches = ROW_COUNT;
    UPDATE public.ladder_entries SET active=false WHERE season_id=s.id AND player_id=player;
  ELSE
    SELECT position INTO rank_position FROM public.ladder_entries WHERE season_id=s.id AND player_id=player;
    IF FOUND THEN
      UPDATE public.ladder_entries SET active=true WHERE season_id=s.id AND player_id=player;
    ELSE
      SELECT coalesce(max(position),0)+1 INTO rank_position FROM public.ladder_entries WHERE season_id=s.id;
      INSERT INTO public.ladder_entries(season_id,player_id,position) VALUES (s.id,player,rank_position);
      INSERT INTO public.ladder_rank_history(season_id,player_id,new_position,reason)
      VALUES (s.id,player,rank_position,CASE WHEN s.status='draft' THEN 'initial' ELSE 'new_player' END);
    END IF;

  END IF;
  RETURN jsonb_build_object('success',true,'cancelled_matches',cancelled_matches);
END;
$$;

CREATE OR REPLACE FUNCTION public.run_self_signup_starts()
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=''
AS $$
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
          JOIN public.club_players c ON c.id=e.player_id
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
$$;

REVOKE ALL ON FUNCTION public.app_get_signup_seasons(text),
 public.app_set_my_season_signup(uuid,boolean),public.run_self_signup_starts()
 FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_signup_seasons(text),
 public.app_set_my_season_signup(uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.run_self_signup_starts() TO service_role;

DO $$
BEGIN
  IF to_regnamespace('cron') IS NOT NULL THEN
    PERFORM cron.schedule('bal-enzo-zelfinschrijving','*/10 * * * *','SELECT public.run_self_signup_starts();');
  END IF;
END $$;
COMMIT;
NOTIFY pgrst,'reload schema';
