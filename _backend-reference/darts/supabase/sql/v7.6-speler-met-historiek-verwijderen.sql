BEGIN;

ALTER TABLE public.club_players ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conrelid='public.club_players'::regclass
      AND conname='club_players_deleted_identity_check'
  ) THEN
    ALTER TABLE public.club_players ADD CONSTRAINT club_players_deleted_identity_check CHECK (
      deleted_at IS NULL OR (NOT active AND profile_id IS NULL AND ado_player_id IS NULL
        AND first_name='Verwijderde' AND last_name='speler' AND display_name='Verwijderde speler')
    );
  END IF;
END $$;


CREATE OR REPLACE FUNCTION public.admin_get_club_players()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_players jsonb;

BEGIN

    IF NOT public.is_darts_admin() THEN
        RAISE EXCEPTION
            'Geen beheerdersrechten.';
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'player_id', cp.id,
                'first_name', cp.first_name,
                'last_name', cp.last_name,
                'display_name', cp.display_name,
                'active', cp.active,

                'profile_id', cp.profile_id,
                'has_account',
                    cp.profile_id IS NOT NULL,

                'avatar_url', p.avatar_url,
                'role', p.role,

                'ado_player_id',
                    cp.ado_player_id,

                'ado_team',
                    ap.team_name,

                'ado_division',
                    ap.division,

                'has_pin',
                    pp.player_id IS NOT NULL,

                'must_change_pin',
                    COALESCE(
                        pp.must_change_pin,
                        false
                    ),

                'pin_locked',
                    COALESCE(
                        pp.locked_until > now(),
                        false
                    ),

                'created_at',
                    cp.created_at
            )
            ORDER BY
                cp.active DESC,
                cp.last_name,
                cp.first_name
        ),
        '[]'::jsonb
    )
    INTO v_players

    FROM public.club_players cp

    LEFT JOIN public.profiles p
        ON p.id = cp.profile_id

    LEFT JOIN public.ado_club_players ap
        ON ap.ado_player_id = cp.ado_player_id

    LEFT JOIN public.player_pins pp
        ON pp.player_id = cp.id
    WHERE cp.deleted_at IS NULL;

    RETURN jsonb_build_object(
        'success', true,
        'player_count',
            jsonb_array_length(v_players),
        'players', v_players
    );

END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_delete_club_player(p_player_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=''
AS $$
DECLARE
  replacement constant text := 'Verwijderde speler';
  cancelled_ids uuid[];
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  PERFORM 1 FROM public.club_players WHERE id=p_player_id AND deleted_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Speler niet gevonden of al verwijderd.'; END IF;

  DELETE FROM public.self_signup_league WHERE player_id=p_player_id;
  DELETE FROM public.player_pins WHERE player_id=p_player_id;

  -- Keep the audit trail without depending on the club player record.
  UPDATE public.darts_admin_audit
  SET player_id=NULL, details=coalesce(details,'{}'::jsonb) || jsonb_build_object('deleted_player_id',p_player_id)
  WHERE player_id=p_player_id;
  BEGIN
    DELETE FROM public.club_players WHERE id=p_player_id;
  EXCEPTION WHEN foreign_key_violation THEN
    UPDATE public.club_players SET active=false,profile_id=NULL,ado_player_id=NULL,
      first_name='Verwijderde',last_name='speler',display_name=replacement,
      updated_at=now(),deleted_at=now()
    WHERE id=p_player_id;

    UPDATE public.ladder_entries SET active=false WHERE player_id=p_player_id;
    UPDATE public.league_entries SET active=false WHERE player_id=p_player_id;

    WITH cancelled AS (
      UPDATE public.darts_matches SET
        status='cancelled',board_id=NULL,device_id=NULL,revision=revision+1,updated_at=now()
      WHERE p_player_id IN (player1_id,player2_id) AND NOT result_processed
        AND status IN ('scheduled','postponed','awaiting_start_confirmation','in_progress','paused','awaiting_result_confirmation')
      RETURNING id
    )
    SELECT array_agg(id) INTO cancelled_ids FROM cancelled;
    UPDATE public.darts_legs SET status='cancelled'
      WHERE match_id=ANY(cancelled_ids) AND status='in_progress';
    UPDATE public.match_confirmations SET invalidated_at=now()
      WHERE match_id=ANY(cancelled_ids) AND invalidated_at IS NULL;
    UPDATE public.challenges SET status='cancelled',updated_at=now()
      WHERE p_player_id IN (challenger_id,opponent_id) AND status IN ('pending','accepted','in_progress')
        AND NOT EXISTS (SELECT 1 FROM public.darts_matches m WHERE m.challenge_id=challenges.id AND m.status='disputed');

    UPDATE public.darts_matches SET
      player1_name=CASE WHEN player1_id=p_player_id THEN replacement ELSE player1_name END,
      player2_name=CASE WHEN player2_id=p_player_id THEN replacement ELSE player2_name END
    WHERE p_player_id IN (player1_id,player2_id);
  END;

  INSERT INTO public.darts_admin_audit(admin_id,action,details)
  VALUES (auth.uid(),'club_player_deleted',jsonb_build_object(
    'deleted_player_id',p_player_id,'cancelled_matches',coalesce(cardinality(cancelled_ids),0)
  ));
  RETURN jsonb_build_object('success',true,'cancelled_matches',coalesce(cardinality(cancelled_ids),0));
END;
$$;

REVOKE ALL ON FUNCTION public.admin_get_club_players(), public.admin_delete_club_player(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_get_club_players(), public.admin_delete_club_player(uuid) TO authenticated;

COMMIT;
NOTIFY pgrst,'reload schema';
