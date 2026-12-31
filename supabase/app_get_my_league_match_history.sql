-- Bal Enzo Club App V7.10.57
-- Leest uitsluitend de League-wedstrijdhistoriek van de aangemelde gebruiker.
-- Geen tabellen of bestaande gegevens worden gewijzigd.

CREATE OR REPLACE FUNCTION public.app_get_my_league_match_history()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_profile_id uuid := auth.uid();
  v_player_id uuid;
  v_player_name text;
  v_matches jsonb;
  v_matches_played bigint := 0;
  v_matches_won bigint := 0;
  v_matches_lost bigint := 0;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Je moet ingelogd zijn.';
  END IF;

  SELECT lp.id, lp.display_name
  INTO v_player_id, v_player_name
  FROM public.league_players lp
  WHERE lp.profile_id = v_profile_id
  ORDER BY lp.updated_at DESC
  LIMIT 1;

  IF v_player_id IS NULL THEN
    RETURN jsonb_build_object(
      'player_name', NULL,
      'matches', '[]'::jsonb,
      'matches_played', 0,
      'matches_won', 0,
      'matches_lost', 0
    );
  END IF;

  SELECT
    coalesce(
      jsonb_agg(
        jsonb_build_object(
          'match_id', m.id,
          'season_name', s.name,
          'division_name', d.name,
          'round_number', r.round_number,
          'opponent_name',
            CASE WHEN m.player1_id = v_player_id
              THEN m.player2_name ELSE m.player1_name END,
          'my_legs',
            CASE WHEN m.player1_id = v_player_id
              THEN m.player1_legs ELSE m.player2_legs END,
          'opponent_legs',
            CASE WHEN m.player1_id = v_player_id
              THEN m.player2_legs ELSE m.player1_legs END,
          'won',
            m.winner_side = CASE WHEN m.player1_id = v_player_id THEN 1 ELSE 2 END,
          'forfeit', m.status = 'forfeit',
          'played_at', coalesce(
            m.result_confirmed_at,
            m.completed_at,
            m.updated_at,
            m.created_at
          ),
          'starting_score', m.starting_score,
          'best_of', m.best_of
        )
        ORDER BY
          coalesce(m.result_confirmed_at,m.completed_at,m.updated_at,m.created_at) DESC,
          m.created_at DESC
      ),
      '[]'::jsonb
    ),
    count(*),
    count(*) FILTER (
      WHERE m.winner_side = CASE WHEN m.player1_id = v_player_id THEN 1 ELSE 2 END
    ),
    count(*) FILTER (
      WHERE m.winner_side <> CASE WHEN m.player1_id = v_player_id THEN 1 ELSE 2 END
    )
  INTO v_matches, v_matches_played, v_matches_won, v_matches_lost
  FROM public.darts_matches m
  LEFT JOIN public.competition_seasons s ON s.id = m.season_id
  LEFT JOIN public.league_divisions d ON d.id = m.division_id
  LEFT JOIN public.league_rounds r ON r.id = m.league_round_id
  WHERE m.competition = 'league'
    AND m.status IN ('completed','forfeit')
    AND m.result_processed = true
    AND m.result_confirmed_at IS NOT NULL
    AND m.winner_side IN (1,2)
    AND (m.player1_id = v_player_id OR m.player2_id = v_player_id);

  RETURN jsonb_build_object(
    'player_name', v_player_name,
    'matches', v_matches,
    'matches_played', v_matches_played,
    'matches_won', v_matches_won,
    'matches_lost', v_matches_lost
  );
END;
$function$;

GRANT EXECUTE ON FUNCTION public.app_get_my_league_match_history() TO authenticated;
