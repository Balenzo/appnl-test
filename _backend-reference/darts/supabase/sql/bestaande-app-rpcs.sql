-- Bal Enzo Darts | Pakket B | na Pakket A
-- Nieuwe RPCs; geen wijzigingen aan bestaande data of functies.
BEGIN;

CREATE OR REPLACE FUNCTION public.app_get_competition_seasons() RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
RETURN (SELECT jsonb_build_object('seasons',coalesce(jsonb_agg(jsonb_build_object('id',id,'competition',competition,'name',name,'status',status,'start_date',start_date,'end_date',end_date,'settings',settings) ORDER BY start_date DESC NULLS LAST),'[]'::jsonb)) FROM public.competition_seasons WHERE status IN ('active','finished','archived'));
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_competition_seasons() FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_competition_seasons() TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_ladder_ranking(p_season_id uuid) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
IF NOT EXISTS (SELECT 1 FROM public.competition_seasons WHERE id=p_season_id AND competition='ladder' AND status IN ('active','finished','archived')) THEN RAISE EXCEPTION 'Seizoen niet beschikbaar.'; END IF;
RETURN (SELECT jsonb_build_object('season_id',p_season_id,'ranking',coalesce(jsonb_agg(jsonb_build_object('player_id',e.player_id,'position',e.position,'player_name',c.display_name,'avatar_url',p.avatar_url,'active',e.active AND c.active) ORDER BY e.position),'[]'::jsonb)) FROM public.ladder_entries e JOIN public.club_players c ON c.id=e.player_id LEFT JOIN public.profiles p ON p.id=c.profile_id WHERE e.season_id=p_season_id);
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_ladder_ranking(uuid) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_ladder_ranking(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_league_divisions(p_season_id uuid) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
IF NOT EXISTS (SELECT 1 FROM public.competition_seasons WHERE id=p_season_id AND competition='league' AND status IN ('active','finished','archived')) THEN RAISE EXCEPTION 'Seizoen niet beschikbaar.'; END IF;
RETURN (SELECT jsonb_build_object('season_id',p_season_id,'divisions',coalesce(jsonb_agg(jsonb_build_object('id',d.id,'name',d.name,'division_number',d.division_number,'standings',(SELECT coalesce(jsonb_agg(to_jsonb(s) ORDER BY s.position),'[]'::jsonb) FROM public.get_league_standings(d.id) s)) ORDER BY d.division_number),'[]'::jsonb)) FROM public.league_divisions d WHERE d.season_id=p_season_id);
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_league_divisions(uuid) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_league_divisions(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_my_matches(p_limit integer, p_offset integer) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 100 OR p_offset IS NULL OR p_offset<0 THEN RAISE EXCEPTION 'Ongeldige paginering.'; END IF;
RETURN (SELECT jsonb_build_object('matches',coalesce(jsonb_agg(q.data ORDER BY q.sort_date,q.id),'[]'::jsonb)) FROM (SELECT m.id,coalesce(m.deadline_at,m.scheduled_at,m.created_at) sort_date,jsonb_build_object('match_id',m.id,'competition',m.competition,'season_id',m.season_id,'division_id',m.division_id,'player1_id',m.player1_id,'player2_id',m.player2_id,'player1_name',m.player1_name,'player2_name',m.player2_name,'player1_legs',m.player1_legs,'player2_legs',m.player2_legs,'status',m.status,'deadline_at',m.deadline_at,'scheduled_at',m.scheduled_at,'best_of',m.best_of,'starting_score',m.starting_score,'double_out',m.double_out,'winner_side',m.winner_side,'result_processed',m.result_processed) data FROM public.darts_matches m WHERE public.current_club_player() IN (m.player1_id,m.player2_id) AND m.competition IN ('ladder','league','challenge') AND m.status NOT IN ('completed','forfeit','cancelled') AND (m.season_id IS NULL OR EXISTS (SELECT 1 FROM public.competition_seasons s WHERE s.id=m.season_id AND s.status='active')) ORDER BY sort_date,m.id LIMIT p_limit OFFSET p_offset) q);
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_my_matches(integer, integer) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_my_matches(integer, integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_my_challenges(p_limit integer, p_offset integer) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 100 OR p_offset IS NULL OR p_offset<0 THEN RAISE EXCEPTION 'Ongeldige paginering.'; END IF;
RETURN (SELECT jsonb_build_object('challenges',coalesce(jsonb_agg(to_jsonb(q) ORDER BY q.created_at DESC,q.id),'[]'::jsonb)) FROM (SELECT c.id,c.challenger_id,c.opponent_id,a.display_name challenger_name,b.display_name opponent_name,c.status,c.message,c.best_of,c.starting_score,c.double_out,c.proposed_at,c.scheduled_at,c.created_at FROM public.challenges c JOIN public.club_players a ON a.id=c.challenger_id JOIN public.club_players b ON b.id=c.opponent_id WHERE public.current_club_player() IN (c.challenger_id,c.opponent_id) ORDER BY c.created_at DESC,c.id LIMIT p_limit OFFSET p_offset) q);
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_my_challenges(integer, integer) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_my_challenges(integer, integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_club_players() RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
RETURN (SELECT jsonb_build_object('players',coalesce(jsonb_agg(jsonb_build_object('player_id',c.id,'player_name',c.display_name,'avatar_url',p.avatar_url) ORDER BY c.display_name,c.id),'[]'::jsonb)) FROM public.club_players c LEFT JOIN public.profiles p ON p.id=c.profile_id WHERE c.active);
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_club_players() FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_club_players() TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_live_scores() RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
RETURN (SELECT jsonb_build_object('matches',coalesce(jsonb_agg(jsonb_build_object('match_id',m.id,'competition',m.competition,'season_id',m.season_id,'division_id',m.division_id,'player1_id',m.player1_id,'player2_id',m.player2_id,'player1_name',m.player1_name,'player2_name',m.player2_name,'player1_legs',m.player1_legs,'player2_legs',m.player2_legs,'status',m.status,'deadline_at',m.deadline_at,'scheduled_at',m.scheduled_at,'best_of',m.best_of,'starting_score',m.starting_score,'double_out',m.double_out,'winner_side',m.winner_side,'result_processed',m.result_processed,'board_name',b.name,'leg_number',l.leg_number,'player1_remaining',l.player1_remaining,'player2_remaining',l.player2_remaining,'current_side',l.current_side,'updated_at',m.updated_at) ORDER BY b.board_number,m.id),'[]'::jsonb)) FROM public.darts_matches m LEFT JOIN public.dartboards b ON b.id=m.board_id LEFT JOIN LATERAL (SELECT leg_number,player1_remaining,player2_remaining,current_side FROM public.darts_legs WHERE match_id=m.id AND status='in_progress' ORDER BY leg_number DESC LIMIT 1) l ON true WHERE m.competition IN ('ladder','league','challenge') AND m.status IN ('in_progress','paused','awaiting_result_confirmation'));
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_live_scores() FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_live_scores() TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_competition_matches(p_season_id uuid, p_limit integer, p_offset integer) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 100 OR p_offset IS NULL OR p_offset<0 THEN RAISE EXCEPTION 'Ongeldige paginering.'; END IF;
IF NOT EXISTS (SELECT 1 FROM public.competition_seasons WHERE id=p_season_id AND status IN ('active','finished','archived')) THEN RAISE EXCEPTION 'Seizoen niet beschikbaar.'; END IF;
RETURN (SELECT jsonb_build_object('matches',coalesce(jsonb_agg(q.data ORDER BY q.sort_date,q.id),'[]'::jsonb)) FROM (SELECT m.id,coalesce(m.deadline_at,m.scheduled_at,m.created_at) sort_date,jsonb_build_object('match_id',m.id,'competition',m.competition,'season_id',m.season_id,'division_id',m.division_id,'player1_id',m.player1_id,'player2_id',m.player2_id,'player1_name',m.player1_name,'player2_name',m.player2_name,'player1_legs',m.player1_legs,'player2_legs',m.player2_legs,'status',m.status,'deadline_at',m.deadline_at,'scheduled_at',m.scheduled_at,'best_of',m.best_of,'starting_score',m.starting_score,'double_out',m.double_out,'winner_side',m.winner_side,'result_processed',m.result_processed) data FROM public.darts_matches m WHERE m.season_id=p_season_id AND m.competition IN ('ladder','league') ORDER BY sort_date,m.id LIMIT p_limit OFFSET p_offset) q);
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_competition_matches(uuid, integer, integer) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_competition_matches(uuid, integer, integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_my_player() RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
RETURN (SELECT jsonb_build_object('player',(SELECT jsonb_build_object('player_id',c.id,'player_name',c.display_name,'active',c.active,'has_pin',EXISTS(SELECT 1 FROM public.player_pins pp WHERE pp.player_id=c.id)) FROM public.club_players c WHERE c.profile_id=auth.uid() LIMIT 1)));
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_my_player() FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_my_player() TO authenticated;

CREATE OR REPLACE FUNCTION public.app_get_tablet_home(p_device_token text) RETURNS jsonb
LANGUAGE plpgsql  SECURITY DEFINER SET search_path TO '' AS $b$
BEGIN

RETURN jsonb_build_object('board',public.get_board_status(p_device_token),'matches',public.get_board_matches(p_device_token,NULL),'players',public.get_board_players(p_device_token));
END;
$b$;

REVOKE ALL ON FUNCTION public.app_get_tablet_home(text) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.app_get_tablet_home(text) TO authenticated, anon;

COMMIT;

NOTIFY pgrst, 'reload schema';