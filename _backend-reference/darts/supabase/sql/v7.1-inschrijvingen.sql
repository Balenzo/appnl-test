BEGIN;

CREATE OR REPLACE FUNCTION public.admin_batch_enroll_players(
  p_season_id uuid, p_player_ids uuid[], p_division_id uuid DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  season public.competition_seasons%ROWTYPE;
  player_id_selected uuid;
  added integer := 0;
  skipped integer := 0;
BEGIN
  IF NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  IF cardinality(p_player_ids) IS NULL OR cardinality(p_player_ids) NOT BETWEEN 1 AND 500
     OR array_position(p_player_ids,NULL::uuid) IS NOT NULL THEN
    RAISE EXCEPTION 'Selecteer 1 tot 500 spelers.';
  END IF;

  PERFORM pg_advisory_xact_lock(827364293::bigint);
  SELECT * INTO season FROM public.competition_seasons WHERE id=p_season_id FOR UPDATE;
  IF NOT FOUND OR NOT (
    (season.competition='ladder' AND season.status IN ('draft','active') AND p_division_id IS NULL)
    OR (season.competition='league' AND season.status='draft' AND p_division_id IS NOT NULL)
  ) THEN
    RAISE EXCEPTION 'Dit seizoen of deze reeks is niet beschikbaar voor inschrijvingen.';
  END IF;
  IF p_division_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.league_divisions WHERE id=p_division_id AND season_id=season.id
  ) THEN
    RAISE EXCEPTION 'Reeks niet gevonden in dit seizoen.';
  END IF;

  FOREACH player_id_selected IN ARRAY p_player_ids LOOP
    IF season.competition='ladder' THEN
      IF EXISTS (SELECT 1 FROM public.ladder_entries
        WHERE season_id=season.id AND player_id=player_id_selected AND active) THEN
        skipped := skipped+1;
        CONTINUE;
      END IF;
      PERFORM public.admin_save_ladder_entry(season.id,player_id_selected,true);
    ELSE
      IF EXISTS (SELECT 1 FROM public.league_entries
        WHERE season_id=season.id AND player_id=player_id_selected AND active) THEN
        skipped := skipped+1;
        CONTINUE;
      END IF;
      PERFORM public.admin_save_league_entry(season.id,player_id_selected,p_division_id,true,NULL);
    END IF;
    added := added+1;
  END LOOP;
  RETURN jsonb_build_object('success',true,'added',added,'skipped',skipped);
END;
$$;

REVOKE ALL ON FUNCTION public.admin_batch_enroll_players(uuid,uuid[],uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.admin_batch_enroll_players(uuid,uuid[],uuid) TO authenticated;

COMMIT;
NOTIFY pgrst, 'reload schema';
