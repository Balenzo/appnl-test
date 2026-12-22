BEGIN;

CREATE TABLE IF NOT EXISTS public.self_signup_league (
  season_id uuid NOT NULL REFERENCES public.competition_seasons(id) ON DELETE CASCADE,
  player_id uuid NOT NULL REFERENCES public.club_players(id),
  joined_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  PRIMARY KEY (season_id,player_id)
);
CREATE TABLE IF NOT EXISTS public.self_signup_seasons (
  season_id uuid PRIMARY KEY REFERENCES public.competition_seasons(id) ON DELETE CASCADE
);
ALTER TABLE public.self_signup_league ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.self_signup_seasons ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.self_signup_league, public.self_signup_seasons FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.admin_create_signup_season(
  p_competition text,p_name text,p_start_date date,p_end_date date DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=''
AS $$
DECLARE result jsonb;
BEGIN
  result := public.admin_create_darts_season(p_competition,p_name,p_start_date,p_end_date);
  INSERT INTO public.self_signup_seasons(season_id) VALUES ((result->>'season_id')::uuid);
  RETURN result;
END;
$$;

CREATE OR REPLACE FUNCTION public.app_get_signup_seasons(p_competition text)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=''
AS $$
DECLARE player uuid;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Log eerst in.'; END IF;
  SELECT id INTO player FROM public.club_players WHERE profile_id=auth.uid() AND active;
  RETURN jsonb_build_object('linked',player IS NOT NULL,'seasons',coalesce((
    SELECT jsonb_agg(jsonb_build_object(
      'id',s.id,'name',s.name,'status',s.status,'start_date',s.start_date,
      'enrolled',COALESCE(l.active,false) OR COALESCE(e.active,false) OR q.player_id IS NOT NULL,
      'can_join',c.enabled AND (s.end_date IS NULL OR s.end_date >= (now() AT TIME ZONE 'Europe/Brussels')::date)
        AND (s.competition='ladder' OR (s.status='draft' AND auto.season_id IS NOT NULL
          AND NOT EXISTS(SELECT 1 FROM public.league_rounds r WHERE r.season_id=s.id)
          AND NOT EXISTS(SELECT 1 FROM public.league_divisions d WHERE d.season_id=s.id))),
      'division',d.name
    ) ORDER BY s.start_date,s.name)
    FROM public.competition_seasons s
    JOIN public.competition_settings c ON c.competition=s.competition
    LEFT JOIN public.self_signup_seasons auto ON auto.season_id=s.id
    LEFT JOIN public.ladder_entries l ON l.season_id=s.id AND l.player_id=player
    LEFT JOIN public.league_entries e ON e.season_id=s.id AND e.player_id=player
    LEFT JOIN public.league_divisions d ON d.id=e.division_id AND e.active
    LEFT JOIN public.self_signup_league q ON q.season_id=s.id AND q.player_id=player
    WHERE s.competition=p_competition AND s.status IN ('draft','active')
      AND (s.competition='ladder' OR s.status='active' OR auto.season_id IS NOT NULL OR e.active)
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
    UPDATE public.league_entries SET active=false WHERE season_id=s.id AND player_id=player;
    DELETE FROM public.self_signup_league WHERE season_id=s.id AND player_id=player;
  ELSIF s.competition='ladder' THEN
    SELECT position INTO rank_position FROM public.ladder_entries WHERE season_id=s.id AND player_id=player;
    IF FOUND THEN
      UPDATE public.ladder_entries SET active=true WHERE season_id=s.id AND player_id=player;
    ELSE
      SELECT coalesce(max(position),0)+1 INTO rank_position FROM public.ladder_entries WHERE season_id=s.id;
      INSERT INTO public.ladder_entries(season_id,player_id,position) VALUES (s.id,player,rank_position);
      INSERT INTO public.ladder_rank_history(season_id,player_id,new_position,reason)
      VALUES (s.id,player,rank_position,CASE WHEN s.status='draft' THEN 'initial' ELSE 'new_player' END);
    END IF;
  ELSE
    IF s.status<>'draft' OR NOT EXISTS (SELECT 1 FROM public.self_signup_seasons WHERE season_id=s.id)
       OR EXISTS (SELECT 1 FROM public.league_divisions WHERE season_id=s.id)
       OR EXISTS (SELECT 1 FROM public.league_rounds WHERE season_id=s.id) THEN
      RAISE EXCEPTION 'De inschrijvingen voor dit League-seizoen zijn gesloten.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.self_signup_league WHERE season_id=s.id AND player_id=player)
       AND (SELECT count(*) FROM public.self_signup_league q JOIN public.club_players c ON c.id=q.player_id
            WHERE q.season_id=s.id AND c.active)>=32 THEN
      RAISE EXCEPTION 'De League zit vol (32 spelers).';
    END IF;
    INSERT INTO public.self_signup_league(season_id,player_id) VALUES(s.id,player) ON CONFLICT DO NOTHING;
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
  players uuid[];
  size integer;
  rounds integer;
  divisions integer;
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
      -- Existing manually configured League seasons stay under the current admin workflow.
      IF EXISTS (SELECT 1 FROM public.league_divisions WHERE season_id=s.id) THEN CONTINUE; END IF;
      SELECT array_agg(q.player_id ORDER BY q.joined_at,q.player_id) INTO players
      FROM public.self_signup_league q JOIN public.club_players c ON c.id=q.player_id
      WHERE q.season_id=s.id AND c.active;
      IF coalesce(cardinality(players),0)<2 THEN CONTINUE; END IF;
      divisions := (cardinality(players)+7)/8;
      size := (cardinality(players)+divisions-1)/divisions;
      rounds := CASE WHEN size%2=0 THEN size-1 ELSE size END;
      IF s.end_date IS NOT NULL AND s.start_date+rounds*coalesce((s.rules->>'round_days')::integer,14)-1>s.end_date THEN
        CONTINUE;
      END IF;
      INSERT INTO public.league_divisions(season_id,division_number,name,max_players)
      SELECT s.id,n,'Reeks ' || n,8 FROM generate_series(1,divisions) n;
      INSERT INTO public.league_entries(season_id,player_id,division_id,active,seed_position)
      SELECT s.id,p.id,d.id,true,((p.ordinality-1)/divisions+1)::integer
      FROM unnest(players) WITH ORDINALITY p(id,ordinality)
      JOIN public.league_divisions d ON d.season_id=s.id AND d.division_number=(p.ordinality-1)%divisions+1;
      PERFORM public.generate_league_schedule(s.id);
      DELETE FROM public.self_signup_league WHERE season_id=s.id;
    END IF;
    UPDATE public.competition_seasons SET status='active' WHERE id=s.id;
    started := started+1;
  END LOOP;
  RETURN started;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_create_signup_season(text,text,date,date),
 public.app_get_signup_seasons(text),public.app_set_my_season_signup(uuid,boolean),public.run_self_signup_starts()
 FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_create_signup_season(text,text,date,date),
 public.app_get_signup_seasons(text),public.app_set_my_season_signup(uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.run_self_signup_starts() TO service_role;

DO $$
BEGIN
  IF to_regnamespace('cron') IS NOT NULL THEN
    PERFORM cron.schedule('bal-enzo-zelfinschrijving','*/10 * * * *','SELECT public.run_self_signup_starts();');
  END IF;
END $$;
COMMIT;
NOTIFY pgrst,'reload schema';
