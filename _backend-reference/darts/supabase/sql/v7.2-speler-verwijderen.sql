BEGIN;

CREATE OR REPLACE FUNCTION public.admin_delete_club_player(p_player_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  linked_table text;
  linked_data text;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;

  PERFORM pg_advisory_xact_lock(827364293::bigint);
  PERFORM 1 FROM public.club_players WHERE id = p_player_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Speler niet gevonden.';
  END IF;

  BEGIN
    UPDATE public.darts_admin_audit
    SET player_id = NULL,
        details = coalesce(details,'{}'::jsonb) || jsonb_build_object('deleted_player_id',p_player_id)
    WHERE player_id = p_player_id;
    DELETE FROM public.player_pins WHERE player_id = p_player_id;
    DELETE FROM public.club_players WHERE id = p_player_id;
  EXCEPTION WHEN foreign_key_violation THEN
    GET STACKED DIAGNOSTICS linked_table = TABLE_NAME;
    linked_data := CASE linked_table
      WHEN 'darts_matches' THEN 'wedstrijden'
      WHEN 'challenges' THEN 'challenges'
      WHEN 'ladder_entries' THEN 'een dartsladderinschrijving'
      WHEN 'ladder_round_players' THEN 'dartsladderrondes'
      WHEN 'ladder_rank_history' THEN 'rankinghistoriek'
      WHEN 'league_entries' THEN 'een League-inschrijving'
      WHEN 'league_final_standings' THEN 'een League-eindklassement'
      WHEN 'match_confirmations' THEN 'wedstrijdbevestigingen'
      WHEN 'darts_match_disputes' THEN 'wedstrijdgeschillen'
      ELSE 'andere gegevens'
    END;
    RAISE EXCEPTION 'Definitief verwijderen kan niet. Deze speler is nog gekoppeld aan %. Ook inactieve spelers behouden die koppeling.', linked_data;
  END;

  INSERT INTO public.darts_admin_audit (admin_id, action, details)
  VALUES (auth.uid(), 'club_player_deleted', jsonb_build_object('deleted_player_id',p_player_id));

  RETURN jsonb_build_object('success',true);
END;
$$;

REVOKE ALL ON FUNCTION public.admin_delete_club_player(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.admin_delete_club_player(uuid) TO authenticated;

COMMIT;
NOTIFY pgrst, 'reload schema';
