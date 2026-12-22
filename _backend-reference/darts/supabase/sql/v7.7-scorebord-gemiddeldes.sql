-- Bal Enzo Darts V7.7 – wedstrijd- en leggemiddeldes op het tablet-scorebord
-- Voer dit script één keer uit in Supabase SQL Editor.
-- Tablet HTML/CSS/JS blijven ongewijzigd; de bestaande WG/LG-velden krijgen nu data.

CREATE OR REPLACE FUNCTION public.get_board_match_state(p_device_token text, p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_device_id uuid;
    v_match public.darts_matches%ROWTYPE;
    v_leg public.darts_legs%ROWTYPE;

    v_visits jsonb;
    v_confirmations jsonb;
    v_completed_legs jsonb;

    v_p1_match_points numeric := 0;
    v_p1_match_darts integer := 0;
    v_p2_match_points numeric := 0;
    v_p2_match_darts integer := 0;
    v_p1_leg_points numeric := 0;
    v_p1_leg_darts integer := 0;
    v_p2_leg_points numeric := 0;
    v_p2_leg_darts integer := 0;

BEGIN

    v_device_id :=
        public.verify_board_device(
            p_device_token
        );

    -- Wedstrijd ophalen en consistent lezen

    SELECT *
    INTO v_match
    FROM public.darts_matches
    WHERE id = p_match_id
    AND device_id = v_device_id
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Wedstrijd niet beschikbaar op deze tablet.';
    END IF;

    -- Huidige of laatste geldige leg

    SELECT *
    INTO v_leg
    FROM public.darts_legs
    WHERE match_id = p_match_id
    AND status <> 'cancelled'
    ORDER BY leg_number DESC
    LIMIT 1;

    -- Scores van de huidige leg

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'visit_id', dv.id,
                'visit_number', dv.visit_number,
                'player_side', dv.player_side,
                'entered_score', dv.entered_score,
                'scored_points', dv.scored_points,
                'darts_thrown', dv.darts_thrown,
                'remaining_before',
                    dv.remaining_before,
                'remaining_after',
                    dv.remaining_after,
                'is_bust', dv.is_bust,
                'is_checkout', dv.is_checkout,
                'checkout_attempts',
                    dv.checkout_attempts
            )
            ORDER BY dv.visit_number
        ),
        '[]'::jsonb
    )
    INTO v_visits

    FROM public.darts_visits dv
    WHERE dv.leg_id = v_leg.id
    AND dv.voided = false;

    -- Gemiddeldes over de volledige wedstrijd en de huidige leg.
    -- WG = 3 darts gemiddeld over alle geldige bezoeken in de match.
    -- LG = 3 darts gemiddeld over alle geldige bezoeken in de huidige leg.

    SELECT
        COALESCE(SUM(dv.scored_points) FILTER (WHERE dv.player_side = 1), 0),
        COALESCE(SUM(dv.darts_thrown) FILTER (WHERE dv.player_side = 1), 0),
        COALESCE(SUM(dv.scored_points) FILTER (WHERE dv.player_side = 2), 0),
        COALESCE(SUM(dv.darts_thrown) FILTER (WHERE dv.player_side = 2), 0)
    INTO
        v_p1_match_points, v_p1_match_darts,
        v_p2_match_points, v_p2_match_darts
    FROM public.darts_visits dv
    JOIN public.darts_legs dl ON dl.id = dv.leg_id
    WHERE dl.match_id = p_match_id
      AND dl.status <> 'cancelled'
      AND dv.voided = false;

    SELECT
        COALESCE(SUM(dv.scored_points) FILTER (WHERE dv.player_side = 1), 0),
        COALESCE(SUM(dv.darts_thrown) FILTER (WHERE dv.player_side = 1), 0),
        COALESCE(SUM(dv.scored_points) FILTER (WHERE dv.player_side = 2), 0),
        COALESCE(SUM(dv.darts_thrown) FILTER (WHERE dv.player_side = 2), 0)
    INTO
        v_p1_leg_points, v_p1_leg_darts,
        v_p2_leg_points, v_p2_leg_darts
    FROM public.darts_visits dv
    WHERE dv.leg_id = v_leg.id
      AND dv.voided = false;

    -- Afgewerkte legs

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'leg_number', dl.leg_number,
                'starting_side', dl.starting_side,
                'winner_side', dl.winner_side,
                'checkout_score', dl.checkout_score,
                'completed_at', dl.completed_at
            )
            ORDER BY dl.leg_number
        ),
        '[]'::jsonb
    )
    INTO v_completed_legs

    FROM public.darts_legs dl
    WHERE dl.match_id = p_match_id
    AND dl.status = 'completed';

    -- Geldige PIN-bevestigingen
    -- Geen pincodes of hashes teruggeven

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'player_side', mc.player_side,
                'type', mc.confirmation_type,
                'confirmed_at', mc.confirmed_at
            )
        ),
        '[]'::jsonb
    )
    INTO v_confirmations

    FROM public.match_confirmations mc
    WHERE mc.match_id = p_match_id
    AND mc.invalidated_at IS NULL;

    RETURN jsonb_build_object(
        'success', true,
        'match_id', v_match.id,
        'competition', v_match.competition,
        'status', v_match.status,
        'revision', v_match.revision,

        'board_id', v_match.board_id,

        'player1_id', v_match.player1_id,
        'player1_name', v_match.player1_name,

        'player2_id', v_match.player2_id,
        'player2_name', v_match.player2_name,

        'starting_score', v_match.starting_score,
        'starting_side', v_match.starting_side,
        'best_of', v_match.best_of,
        'first_to', (v_match.best_of + 1) / 2,
        'double_out', v_match.double_out,

        'player1_legs', v_match.player1_legs,
        'player2_legs', v_match.player2_legs,

        'winner_side', v_match.winner_side,

        'requires_confirmation',
            v_match.requires_confirmation,

        'count_statistics',
            v_match.count_statistics,

        'started_at', v_match.started_at,
        'last_activity_at',
            v_match.last_activity_at,

        'leg_id', v_leg.id,
        'leg_number', v_leg.leg_number,
        'leg_status', v_leg.status,
        'current_side', v_leg.current_side,

        'player1_remaining',
            COALESCE(
                v_leg.player1_remaining,
                v_match.starting_score
            ),

        'player2_remaining',
            COALESCE(
                v_leg.player2_remaining,
                v_match.starting_score
            ),

        'player1_average', round(3.0 * v_p1_match_points / NULLIF(v_p1_match_darts, 0), 2),
        'player2_average', round(3.0 * v_p2_match_points / NULLIF(v_p2_match_darts, 0), 2),
        'player1_leg_average', round(3.0 * v_p1_leg_points / NULLIF(v_p1_leg_darts, 0), 2),
        'player2_leg_average', round(3.0 * v_p2_leg_points / NULLIF(v_p2_leg_darts, 0), 2),

        'visits', v_visits,
        'completed_legs', v_completed_legs,
        'confirmations', v_confirmations,

        'can_undo',
            v_match.status IN (
                'in_progress',
                'awaiting_result_confirmation'
            )
            AND NOT v_match.result_processed
            AND EXISTS (
                SELECT 1
                FROM public.darts_visits dv
                JOIN public.darts_legs dl
                    ON dl.id = dv.leg_id
                WHERE dl.match_id = p_match_id
                AND dl.status <> 'cancelled'
                AND dv.voided = false
            )
    );

END;
$function$;
