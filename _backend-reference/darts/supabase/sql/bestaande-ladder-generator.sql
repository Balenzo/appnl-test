-- Fix 2: gebruik vooraf berekend optimaal schema; kandidaten eenmaal ophalen.
BEGIN;
CREATE OR REPLACE FUNCTION public.generate_ladder_round(p_season_id uuid, p_start_date date DEFAULT CURRENT_DATE)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_settings jsonb;
    v_round_id uuid;
    v_round_number integer;
    v_round_days integer;
    v_max_distance integer;
    v_starting_score integer;
    v_best_of integer;
    v_double_out boolean;
    v_end_date date;

    v_positions integer[];
    v_remaining integer[];
    v_target_pairs integer;

    v_plan jsonb;
    v_pair record;
    v_found_pair boolean;

    v_match_count integer := 0;
    v_bye_count integer := 0;
    v_skipped_count integer := 0;
    v_pending_count integer := 0;
    v_unavailable_count integer := 0;

    v_previous_end date;
    v_season_start date;
    v_season_end date;
BEGIN
    -- Seizoen vergrendelen tegen dubbele generatie

    SELECT
        cs.settings || s.settings,
        s.start_date,
        s.end_date

    INTO
        v_settings,
        v_season_start,
        v_season_end

    FROM public.competition_seasons s

    JOIN public.competition_settings cs
        ON cs.competition = s.competition

    WHERE s.id = p_season_id
    AND s.competition = 'ladder'
    AND s.status = 'active'
    AND cs.enabled = true

    FOR UPDATE OF s;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Geen actief Dartsladder-seizoen.';
    END IF;

    IF p_start_date IS NULL THEN
        RAISE EXCEPTION 'Startdatum ontbreekt.';
    END IF;

    -- Competitie-instellingen ophalen

    v_round_days := COALESCE(
        (v_settings ->> 'round_days')::integer,
        14
    );

    v_max_distance := COALESCE(
        (v_settings ->> 'max_rank_distance')::integer,
        8
    );

    v_starting_score := COALESCE(
        (v_settings ->> 'starting_score')::integer,
        501
    );

    v_best_of := COALESCE(
        (v_settings ->> 'best_of')::integer,
        9
    );

    v_double_out := COALESCE(
        (v_settings ->> 'double_out')::boolean,
        true
    );

    IF v_round_days < 1 OR v_max_distance < 1 THEN
        RAISE EXCEPTION
            'Ongeldige competitie-instellingen.';
    END IF;

    v_end_date :=
        p_start_date + v_round_days - 1;

    IF v_season_start IS NOT NULL
       AND p_start_date < v_season_start
    THEN
        RAISE EXCEPTION
            'Speelronde valt vóór het seizoen.';
    END IF;

    IF v_season_end IS NOT NULL
       AND v_end_date > v_season_end
    THEN
        RAISE EXCEPTION
            'Speelronde valt buiten het seizoen.';
    END IF;

    -- Volgend rondenummer bepalen

    SELECT
        COALESCE(max(round_number), 0) + 1,
        max(end_date)

    INTO
        v_round_number,
        v_previous_end

    FROM public.ladder_rounds
    WHERE season_id = p_season_id;

    IF v_previous_end IS NOT NULL
       AND p_start_date <= v_previous_end
    THEN
        RAISE EXCEPTION
            'Deze speelronde overlapt een bestaande ronde.';
    END IF;

    -- Vorige speelrondes afsluiten
    -- Openstaande wedstrijden blijven bestaan

    UPDATE public.ladder_rounds
    SET
        status = 'finished',
        finished_at = now()
    WHERE season_id = p_season_id
    AND status = 'active'
    AND end_date < p_start_date;

    -- Nieuwe speelronde aanmaken

    INSERT INTO public.ladder_rounds (
        season_id,
        round_number,
        start_date,
        end_date,
        status,
        generated_at
    )
    VALUES (
        p_season_id,
        v_round_number,
        p_start_date,
        v_end_date,
        'active',
        now()
    )
    RETURNING id INTO v_round_id;

    -- Spelers en actuele posities vastleggen

    INSERT INTO public.ladder_round_players (
        round_id,
        player_id,
        position_at_start,
        status
    )
    SELECT
        v_round_id,
        e.player_id,
        e.position,

        CASE
            WHEN EXISTS (
                SELECT 1
                FROM public.darts_matches m
                WHERE m.competition = 'ladder'
                AND m.season_id = p_season_id
                AND e.player_id IN (
                    m.player1_id,
                    m.player2_id
                )
                AND m.status NOT IN (
                    'completed',
                    'cancelled',
                    'forfeit'
                )
            ) THEN 'pending_match'

            WHEN e.skip_next_round
                THEN 'skipped'

            WHEN e.unavailable_until IS NOT NULL
                 AND e.unavailable_until >= p_start_date
                THEN 'unavailable'

            ELSE 'available'
        END

    FROM public.ladder_entries e

    JOIN public.club_players cp
        ON cp.id = e.player_id

    WHERE e.season_id = p_season_id
    AND e.active = true
    AND cp.active = true;

    -- Maximaal aantal wedstrijden bepalen

    SELECT array_agg(position_at_start)
    INTO v_positions
    FROM public.ladder_round_players
    WHERE round_id = v_round_id
    AND status = 'available';

    v_target_pairs := public.ladder_max_pairs(
        v_positions,
        v_max_distance
    );

    v_plan := public.ladder_optimal_plan(p_season_id, v_round_id, v_round_number);

    -- Tegenstanders selecteren

    IF jsonb_array_length(v_plan) IS DISTINCT FROM v_target_pairs THEN
        RAISE EXCEPTION 'Optimaal schema heeft onjuist aantal wedstrijden.';
    END IF;
    FOR v_pair IN
        SELECT c.* FROM public.ladder_pairing_candidates(p_season_id,v_round_id) c
        JOIN jsonb_array_elements(v_plan) AS plan(pair)
          ON c.position1=(plan.pair->>0)::integer AND c.position2=(plan.pair->>1)::integer
        ORDER BY c.position1,c.position2
    LOOP
        IF (SELECT count(*) FROM public.ladder_round_players WHERE round_id=v_round_id AND status='available' AND player_id IN (v_pair.player1_id,v_pair.player2_id)) <> 2 THEN
            RAISE EXCEPTION 'Ongeldige of dubbele koppeling.';
        END IF;
                INSERT INTO public.darts_matches (
                    competition,
                    season_id,
                    ladder_round_id,
                    player1_id,
                    player2_id,
                    player1_name,
                    player2_name,
                    starting_score,
                    best_of,
                    double_out,
                    ladder_position1,
                    ladder_position2,
                    status,
                    deadline_at,
                    requires_confirmation,
                    count_statistics
                )
                SELECT
                    'ladder',
                    p_season_id,
                    v_round_id,
                    p1.id,
                    p2.id,
                    p1.display_name,
                    p2.display_name,
                    v_starting_score,
                    v_best_of,
                    v_double_out,
                    v_pair.position1,
                    v_pair.position2,
                    'scheduled',
                    (
                        (v_end_date + 1)::timestamp
                        AT TIME ZONE 'Europe/Brussels'
                    ) - interval '1 second',
                    true,
                    true

                FROM public.club_players p1
                CROSS JOIN public.club_players p2

                WHERE p1.id = v_pair.player1_id
                AND p2.id = v_pair.player2_id;

                -- Beide spelers zijn ingepland

                UPDATE public.ladder_round_players
                SET status = 'paired'
                WHERE round_id = v_round_id
                AND player_id IN (
                    v_pair.player1_id,
                    v_pair.player2_id
                );

                v_match_count := v_match_count + 1;
    END LOOP;
    IF v_match_count <> v_target_pairs THEN
        RAISE EXCEPTION 'Wedstrijdgeneratie onvolledig.';
    END IF;

    -- Overblijvende spelers krijgen een bye

    UPDATE public.ladder_round_players
    SET status = 'bye'
    WHERE round_id = v_round_id
    AND status = 'available';

    -- Eenmalige afwezigheid resetten

    UPDATE public.ladder_entries e
    SET skip_next_round = false
    WHERE e.season_id = p_season_id
    AND e.skip_next_round = true
    AND EXISTS (
        SELECT 1
        FROM public.ladder_round_players rp
        WHERE rp.round_id = v_round_id
        AND rp.player_id = e.player_id
    );

    -- Samenvatting berekenen

    SELECT
        count(*) FILTER (WHERE status = 'bye'),
        count(*) FILTER (WHERE status = 'skipped'),
        count(*) FILTER (
            WHERE status = 'pending_match'
        ),
        count(*) FILTER (
            WHERE status = 'unavailable'
        )

    INTO
        v_bye_count,
        v_skipped_count,
        v_pending_count,
        v_unavailable_count

    FROM public.ladder_round_players
    WHERE round_id = v_round_id;

    RETURN jsonb_build_object(
        'success', true,
        'round_id', v_round_id,
        'round_number', v_round_number,
        'start_date', p_start_date,
        'end_date', v_end_date,
        'matches_created', v_match_count,
        'players_paired', v_match_count * 2,
        'players_without_match', v_bye_count,
        'players_skipped', v_skipped_count,
        'players_pending', v_pending_count,
        'players_unavailable', v_unavailable_count
    );

END;
$function$
;
REVOKE ALL ON FUNCTION public.generate_ladder_round(uuid,date) FROM PUBLIC, anon, authenticated;
COMMIT;

SELECT 'C3B Fix 2 geïnstalleerd' AS status;
