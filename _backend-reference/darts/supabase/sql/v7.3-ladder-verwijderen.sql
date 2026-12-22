BEGIN;

CREATE OR REPLACE FUNCTION public.admin_remove_ladder_setup(
  p_season_id uuid, p_player_id uuid DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  PERFORM 1 FROM public.competition_seasons
  WHERE id=p_season_id AND competition='ladder' AND status IN ('draft','active')
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Dit ladderseizoen kan niet worden gewijzigd.'; END IF;

  IF p_player_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM public.ladder_rounds WHERE season_id=p_season_id)
       OR EXISTS (SELECT 1 FROM public.darts_matches WHERE season_id=p_season_id) THEN
      RAISE EXCEPTION 'Dit seizoen heeft al rondes of wedstrijden. Het seizoen en de historiek blijven bewaard.';
    END IF;
    IF EXISTS (SELECT 1 FROM public.competition_seasons WHERE previous_season_id=p_season_id) THEN
      RAISE EXCEPTION 'Een volgend seizoen verwijst nog naar dit ladderseizoen.';
    END IF;
    DELETE FROM public.ladder_rank_history WHERE season_id=p_season_id;
    DELETE FROM public.ladder_entries WHERE season_id=p_season_id;
    DELETE FROM public.competition_seasons WHERE id=p_season_id;
  ELSE
    IF EXISTS (
      SELECT 1 FROM public.ladder_round_players rp JOIN public.ladder_rounds r ON r.id=rp.round_id
      WHERE r.season_id=p_season_id AND rp.player_id=p_player_id
    ) OR EXISTS (
      SELECT 1 FROM public.darts_matches
      WHERE season_id=p_season_id AND p_player_id IN (player1_id,player2_id)
    ) THEN
      RAISE EXCEPTION 'Deze speler staat al in een ladderronde of wedstrijd van dit seizoen.';
    END IF;
    DELETE FROM public.ladder_entries WHERE season_id=p_season_id AND player_id=p_player_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'De speler staat niet ingeschreven in dit seizoen.'; END IF;
    DELETE FROM public.ladder_rank_history WHERE season_id=p_season_id AND player_id=p_player_id;
    SET CONSTRAINTS public.ladder_entries_season_id_position_key DEFERRED;
    WITH positions AS (
      SELECT player_id,row_number() OVER (ORDER BY position)::integer AS new_position
      FROM public.ladder_entries WHERE season_id=p_season_id
    )
    UPDATE public.ladder_entries e SET position=p.new_position
    FROM positions p WHERE e.season_id=p_season_id AND e.player_id=p.player_id
      AND e.position<>p.new_position;
  END IF;

  INSERT INTO public.darts_admin_audit (admin_id,action,details)
  VALUES (auth.uid(),CASE WHEN p_player_id IS NULL THEN 'ladder_season_deleted' ELSE 'ladder_entry_removed' END,
    jsonb_build_object('season_id',p_season_id,'player_id',p_player_id));
  RETURN jsonb_build_object('success',true);
END;
$$;

REVOKE ALL ON FUNCTION public.admin_remove_ladder_setup(uuid,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.admin_remove_ladder_setup(uuid,uuid) TO authenticated;

COMMIT;
NOTIFY pgrst, 'reload schema';
