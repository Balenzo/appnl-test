-- Alle rijen moeten beschikbaar zijn voordat je V7 installeert.
SELECT function_name, to_regprocedure('public.' || function_name) IS NOT NULL AS beschikbaar
FROM unnest(ARRAY[
  'is_darts_admin()',
  'app_get_competition_seasons()',
  'app_get_ladder_ranking(uuid)',
  'app_get_league_divisions(uuid)',
  'app_get_my_matches(integer,integer)',
  'app_get_my_challenges(integer,integer)',
  'app_get_club_players()',
  'app_get_live_scores()',
  'app_get_competition_matches(uuid,integer,integer)',
  'app_get_my_player()',
  'app_get_tablet_home(text)',
  'activate_dartboard(text,text)',
  'create_board_pairing_code(uuid)',
  'create_board_replacement_code(uuid)',
  'revoke_board_device(uuid)',
  'get_board_match_state(text,uuid)',
  'get_match_result_confirmation(text,uuid)',
  'reserve_board_match(text,uuid)',
  'confirm_match_start(text,uuid,integer,text,integer)',
  'confirm_match_result(text,uuid,integer,text,integer)',
  'submit_darts_score(text,uuid,integer,integer,uuid,integer,integer,boolean,boolean)',
  'finalize_board_match(text,uuid,integer)',
  'tablet_admin_login(text,uuid,text)',
  'tablet_admin_logout(text,text)',
  'run_ladder_scheduler()',
  'run_league_scheduler()',
  'ladder_optimal_plan(uuid,uuid,integer)',
  'admin_get_season_management(uuid)',
  'admin_get_darts_matches(text,text,text,integer,integer)',
  'admin_get_competition_settings()',
  'get_player_darts_statistics(uuid,text,uuid,integer)',
  'get_player_match_history(uuid,text,uuid,integer,integer)'
]) AS required(function_name)
ORDER BY beschikbaar, function_name;

SELECT board_number, name, active FROM public.dartboards ORDER BY board_number;
