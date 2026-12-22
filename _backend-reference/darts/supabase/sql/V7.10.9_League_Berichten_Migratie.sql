-- V7.10.9: herstel privéberichten en publiek zichtbare League-inschrijvingen
BEGIN;
GRANT SELECT ON public.player_conversations TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_league_signup_overview()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=public AS $$
DECLARE my_player uuid; result jsonb;
BEGIN
 IF auth.uid() IS NOT NULL THEN
  SELECT id INTO my_player FROM public.club_players WHERE profile_id=auth.uid() AND active=true LIMIT 1;
 END IF;
 SELECT coalesce(jsonb_agg(jsonb_build_object(
  'id',s.id,'name',s.name,'status',s.status,'start_date',s.start_date,'linked',my_player IS NOT NULL,
  'enrolled',CASE WHEN s.status='draft' THEN EXISTS(SELECT 1 FROM public.self_signup_league q WHERE q.season_id=s.id AND q.player_id=my_player)
    ELSE EXISTS(SELECT 1 FROM public.league_entries e WHERE e.season_id=s.id AND e.player_id=my_player AND e.active) END,
  'can_join',auth.uid() IS NOT NULL AND my_player IS NOT NULL AND s.status='draft'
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
COMMIT;
NOTIFY pgrst,'reload schema';
