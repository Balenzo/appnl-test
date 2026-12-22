-- Bal Enzo Darts V7.10.10
-- Beheer van League-inschrijvingen en veilig verwijderen van League-drafts.
-- Spelersaccounts en clubspelersprofielen worden nooit verwijderd.
BEGIN;

-- Een geregistreerd app-profiel volstaat voor League-inschrijving.
-- Indien nog geen clubspelersprofiel bestaat, wordt dit bij de eerste inschrijving aangemaakt.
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
  IF player IS NULL AND EXISTS (SELECT 1 FROM public.club_players WHERE profile_id=auth.uid()) THEN
    RAISE EXCEPTION 'Je bestaande clubspelersprofiel is niet actief. Vraag een beheerder om hulp.';
  END IF;
  IF player IS NULL AND p_join THEN
    INSERT INTO public.club_players(first_name,last_name,display_name,active,profile_id)
    SELECT coalesce(nullif(p.first_name,''),'Speler'),coalesce(p.last_name,''),
      coalesce(nullif(p.display_name,''),concat_ws(' ',p.first_name,p.last_name)),true,p.id
    FROM public.profiles p WHERE p.id=auth.uid()
    RETURNING id INTO player;
    IF player IS NULL THEN RAISE EXCEPTION 'Maak eerst je app-profiel volledig aan.'; END IF;
  END IF;
  IF player IS NULL THEN RAISE EXCEPTION 'Er is geen actief clubspelersprofiel gekoppeld aan je account.'; END IF;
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

CREATE OR REPLACE FUNCTION public.app_get_league_signup_overview()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=public AS $$
DECLARE my_player uuid; has_profile boolean; result jsonb;
BEGIN
 IF auth.uid() IS NOT NULL THEN
   SELECT id INTO my_player FROM public.club_players WHERE profile_id=auth.uid() AND active=true LIMIT 1;
   SELECT EXISTS(SELECT 1 FROM public.profiles WHERE id=auth.uid()) INTO has_profile;
 END IF;
 SELECT coalesce(jsonb_agg(jsonb_build_object(
  'id',s.id,'name',s.name,'status',s.status,'start_date',s.start_date,
  'linked',coalesce(has_profile,false),
  'enrolled',CASE WHEN s.status='draft' THEN EXISTS(SELECT 1 FROM public.self_signup_league q WHERE q.season_id=s.id AND q.player_id=my_player)
    ELSE EXISTS(SELECT 1 FROM public.league_entries e WHERE e.season_id=s.id AND e.player_id=my_player AND e.active) END,
  'can_join',auth.uid() IS NOT NULL AND coalesce(has_profile,false) AND s.status='draft'
    AND EXISTS(SELECT 1 FROM public.self_signup_seasons a WHERE a.season_id=s.id)
    AND NOT EXISTS(SELECT 1 FROM public.league_divisions d WHERE d.season_id=s.id)
    AND NOT EXISTS(SELECT 1 FROM public.league_rounds r WHERE r.season_id=s.id)
    AND EXISTS(SELECT 1 FROM public.competition_settings c WHERE c.competition='league' AND c.enabled)
    AND (s.end_date IS NULL OR s.end_date >= (now() AT TIME ZONE 'Europe/Brussels')::date),
  'players',coalesce((SELECT jsonb_agg(jsonb_build_object('player_name',x.display_name) ORDER BY x.display_name) FROM (
    SELECT cp.display_name FROM public.self_signup_league q JOIN public.club_players cp ON cp.id=q.player_id AND cp.active=true WHERE q.season_id=s.id AND s.status='draft'
    UNION SELECT cp.display_name FROM public.league_entries e JOIN public.club_players cp ON cp.id=e.player_id AND cp.active=true WHERE e.season_id=s.id AND e.active=true AND s.status='active'
  ) x),'[]'::jsonb)
 ) ORDER BY s.start_date,s.name),'[]'::jsonb) INTO result
 FROM public.competition_seasons s WHERE s.competition='league' AND s.status IN ('draft','active')
 AND ((s.status='draft' AND EXISTS(SELECT 1 FROM public.self_signup_seasons a WHERE a.season_id=s.id)) OR s.status='active');
 RETURN jsonb_build_object('seasons',result);
END; $$;
REVOKE ALL ON FUNCTION public.app_get_league_signup_overview() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.app_get_league_signup_overview() TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.app_set_my_season_signup(uuid,boolean) TO authenticated;


CREATE OR REPLACE FUNCTION public.admin_get_league_signup_players(p_season_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE result jsonb;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.competition_seasons
    WHERE id=p_season_id AND competition='league' AND status='draft'
  ) THEN
    RAISE EXCEPTION 'Alleen inschrijvingen van een League-draft kunnen hier worden beheerd.';
  END IF;

  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'player_id',q.player_id,
    'display_name',q.display_name,
    'source',q.source
  ) ORDER BY q.display_name),'[]'::jsonb)
  INTO result
  FROM (
    SELECT DISTINCT ON (cp.id) cp.id AS player_id,cp.display_name,'self_signup'::text AS source
    FROM public.self_signup_league x
    JOIN public.club_players cp ON cp.id=x.player_id
    WHERE x.season_id=p_season_id AND cp.active=true
    UNION ALL
    SELECT cp.id AS player_id,cp.display_name,'league_entry'::text AS source
    FROM public.league_entries e
    JOIN public.club_players cp ON cp.id=e.player_id
    WHERE e.season_id=p_season_id AND e.active=true AND cp.active=true
      AND NOT EXISTS (SELECT 1 FROM public.self_signup_league x WHERE x.season_id=e.season_id AND x.player_id=e.player_id)
  ) q;
  RETURN jsonb_build_object('players',result);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_remove_league_signup_player(
  p_season_id uuid,p_player_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE removed_signup integer:=0; removed_entry integer:=0;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  PERFORM 1 FROM public.competition_seasons
  WHERE id=p_season_id AND competition='league' AND status='draft'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Alleen spelers uit een League-draft kunnen worden verwijderd.'; END IF;
  IF EXISTS (SELECT 1 FROM public.league_rounds WHERE season_id=p_season_id)
     OR EXISTS (SELECT 1 FROM public.darts_matches WHERE season_id=p_season_id) THEN
    RAISE EXCEPTION 'Deze League heeft al rondes of wedstrijden. De inschrijving wordt niet verwijderd om de historiek te beschermen.';
  END IF;

  DELETE FROM public.self_signup_league
  WHERE season_id=p_season_id AND player_id=p_player_id;
  GET DIAGNOSTICS removed_signup=ROW_COUNT;

  DELETE FROM public.league_player_payments
  WHERE season_id=p_season_id AND player_id=p_player_id;

  DELETE FROM public.league_entries
  WHERE season_id=p_season_id AND player_id=p_player_id;
  GET DIAGNOSTICS removed_entry=ROW_COUNT;

  IF removed_signup=0 AND removed_entry=0 THEN
    RAISE EXCEPTION 'Deze speler staat niet ingeschreven in deze League-draft.';
  END IF;

  INSERT INTO public.darts_admin_audit(admin_id,action,details)
  VALUES(auth.uid(),'league_signup_removed',jsonb_build_object(
    'season_id',p_season_id,'player_id',p_player_id,
    'removed_self_signup',removed_signup,'removed_league_entry',removed_entry,
    'profile_preserved',true
  ));
  RETURN jsonb_build_object('success',true,'profile_preserved',true);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_delete_league_draft(p_season_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  PERFORM 1 FROM public.competition_seasons
  WHERE id=p_season_id AND competition='league' AND status='draft'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Alleen een League-draft kan worden verwijderd.'; END IF;
  IF EXISTS (SELECT 1 FROM public.league_rounds WHERE season_id=p_season_id)
     OR EXISTS (SELECT 1 FROM public.darts_matches WHERE season_id=p_season_id) THEN
    RAISE EXCEPTION 'Deze League heeft al rondes of wedstrijden en kan daarom niet als draft worden verwijderd.';
  END IF;
  IF EXISTS (SELECT 1 FROM public.competition_seasons WHERE previous_season_id=p_season_id) THEN
    RAISE EXCEPTION 'Een ander seizoen verwijst nog naar deze League-draft.';
  END IF;

  INSERT INTO public.darts_admin_audit(admin_id,action,details)
  VALUES(auth.uid(),'league_draft_deleted',jsonb_build_object('season_id',p_season_id,'profiles_preserved',true));

  DELETE FROM public.league_player_payments WHERE season_id=p_season_id;
  DELETE FROM public.self_signup_league WHERE season_id=p_season_id;
  DELETE FROM public.self_signup_seasons WHERE season_id=p_season_id;
  DELETE FROM public.league_entries WHERE season_id=p_season_id;
  DELETE FROM public.league_divisions WHERE season_id=p_season_id;
  DELETE FROM public.competition_seasons WHERE id=p_season_id;

  RETURN jsonb_build_object('success',true,'profiles_preserved',true);
END;
$$;

REVOKE ALL ON FUNCTION public.admin_get_league_signup_players(uuid) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.admin_remove_league_signup_player(uuid,uuid) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.admin_delete_league_draft(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_get_league_signup_players(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_remove_league_signup_player(uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_delete_league_draft(uuid) TO authenticated;

COMMIT;
NOTIFY pgrst,'reload schema';
