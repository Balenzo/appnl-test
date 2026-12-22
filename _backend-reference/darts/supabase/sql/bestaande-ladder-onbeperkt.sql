-- C2: beperkte wijziging van drie bestaande beheerfuncties.
BEGIN;
CREATE OR REPLACE FUNCTION public.admin_save_ladder_entry(p_season_id uuid, p_player_id uuid, p_active boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
s public.competition_seasons%ROWTYPE; pos integer;
BEGIN
 IF NOT public.is_darts_admin() THEN RAISE EXCEPTION 'Geen beheerdersrechten.'; END IF;
 PERFORM pg_advisory_xact_lock(827364293::bigint);
 SELECT * INTO s FROM public.competition_seasons WHERE id=p_season_id AND status IN ('draft','active') AND competition='ladder' FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Seizoen niet beschikbaar.'; END IF;
 IF p_active IS NULL OR p_player_id IS NULL THEN RAISE EXCEPTION 'Ongeldige speler.'; END IF;
 IF p_active AND NOT EXISTS(SELECT 1 FROM public.club_players WHERE id=p_player_id AND active) THEN RAISE EXCEPTION 'Speler niet actief.'; END IF;
 IF NOT p_active AND EXISTS(SELECT 1 FROM public.darts_matches WHERE season_id=s.id AND (player1_id=p_player_id OR player2_id=p_player_id) AND status NOT IN ('completed','forfeit','cancelled')) THEN RAISE EXCEPTION 'Speler heeft open wedstrijden.'; END IF;
 SELECT position INTO pos FROM public.ladder_entries WHERE season_id=s.id AND player_id=p_player_id;
 IF NOT FOUND THEN
 IF NOT p_active THEN RAISE EXCEPTION 'Speler niet ingeschreven.'; END IF;
 SELECT coalesce(max(position),0)+1 INTO pos FROM public.ladder_entries WHERE season_id=s.id;
 INSERT INTO public.ladder_entries(season_id,player_id,position) VALUES(s.id,p_player_id,pos);
 INSERT INTO public.ladder_rank_history(season_id,player_id,new_position,reason) VALUES(s.id,p_player_id,pos,CASE WHEN s.status='draft' THEN 'initial' ELSE 'new_player' END);
 ELSE UPDATE public.ladder_entries SET active=p_active WHERE season_id=s.id AND player_id=p_player_id; END IF;
 INSERT INTO public.darts_admin_audit(admin_id,action,details) VALUES(auth.uid(),'ladder_entry_saved',jsonb_build_object('season_id',s.id,'player_id',p_player_id,'active',p_active));
 RETURN jsonb_build_object('success',true);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_update_darts_season(p_season_id uuid, p_name text, p_start_date date, p_end_date date, p_settings jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
s public.competition_seasons%ROWTYPE; k text; v jsonb; n integer;
BEGIN
 IF NOT public.is_darts_admin() THEN RAISE EXCEPTION 'Geen beheerdersrechten.'; END IF;
 PERFORM pg_advisory_xact_lock(827364293::bigint);
 SELECT * INTO s FROM public.competition_seasons WHERE id=p_season_id AND status IN ('draft')  FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Seizoen niet beschikbaar.'; END IF;
 IF p_settings IS NULL OR jsonb_typeof(p_settings)<>'object' THEN RAISE EXCEPTION 'Ongeldige instellingen.'; END IF;
 FOR k,v IN SELECT key,value FROM jsonb_each(p_settings) LOOP
 IF k IN ('double_out','automatic_pairing') THEN
 IF jsonb_typeof(v)<>'boolean' THEN RAISE EXCEPTION 'Boolean vereist: %',k; END IF;
 ELSIF k IN ('starting_score','best_of','round_days','max_rank_distance','season_weeks','promotion_count','relegation_count','win_points','loss_points','division_count','players_per_division') THEN
 IF jsonb_typeof(v)<>'number' OR v::text !~ '^[0-9]+$' THEN RAISE EXCEPTION 'Geheel getal vereist: %',k; END IF;
 n:=v::text::integer;
 IF NOT (CASE k WHEN 'starting_score' THEN n IN (301,501,701) WHEN 'best_of' THEN n BETWEEN 1 AND 99 AND n%2=1 WHEN 'round_days' THEN n BETWEEN 1 AND 365 WHEN 'max_rank_distance' THEN n BETWEEN 1 AND 128 WHEN 'season_weeks' THEN n BETWEEN 1 AND 104 WHEN 'promotion_count' THEN n BETWEEN 0 AND 32 WHEN 'relegation_count' THEN n BETWEEN 0 AND 32 WHEN 'win_points' THEN n BETWEEN 0 AND 100 WHEN 'loss_points' THEN n BETWEEN 0 AND 100 WHEN 'division_count' THEN n BETWEEN 1 AND 32 ELSE n BETWEEN 2 AND 128 END) THEN RAISE EXCEPTION 'Ongeldige waarde: %',k; END IF;
 ELSE RAISE EXCEPTION 'Onbekende instelling: %',k; END IF;
 END LOOP;
 IF p_name IS NULL OR length(trim(p_name)) NOT BETWEEN 1 AND 100 OR p_start_date IS NULL OR p_end_date<p_start_date THEN RAISE EXCEPTION 'Ongeldige seizoensgegevens.'; END IF;
 IF EXISTS(SELECT 1 FROM public.darts_matches WHERE season_id=s.id) OR EXISTS(SELECT 1 FROM public.league_rounds WHERE season_id=s.id) THEN RAISE EXCEPTION 'Kalender bestaat reeds.'; END IF;
 IF EXISTS(SELECT 1 FROM public.competition_seasons WHERE competition=s.competition AND id<>s.id AND lower(trim(name))=lower(trim(p_name))) THEN RAISE EXCEPTION 'Naam bestaat al.'; END IF;
 UPDATE public.competition_seasons SET name=trim(p_name),start_date=p_start_date,end_date=p_end_date,settings=(settings||p_settings) - CASE WHEN s.competition='ladder' THEN 'max_players' ELSE '__unused__' END WHERE id=s.id;
 INSERT INTO public.darts_admin_audit(admin_id,action,details) VALUES(auth.uid(),'competition_season_updated',jsonb_build_object('season_id',p_season_id));
 RETURN jsonb_build_object('success',true);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_activate_darts_season(p_season_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
s public.competition_seasons%ROWTYPE;
BEGIN
 IF NOT public.is_darts_admin() THEN RAISE EXCEPTION 'Geen beheerdersrechten.'; END IF;
 PERFORM pg_advisory_xact_lock(827364293::bigint);
 SELECT * INTO s FROM public.competition_seasons WHERE id=p_season_id AND status IN ('draft')  FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Seizoen niet beschikbaar.'; END IF;
 IF s.start_date IS NULL OR NOT EXISTS(SELECT 1 FROM public.competition_settings WHERE competition=s.competition AND enabled) THEN RAISE EXCEPTION 'Competitie niet beschikbaar.'; END IF;
 IF EXISTS(SELECT 1 FROM public.competition_seasons WHERE competition=s.competition AND status='active') THEN RAISE EXCEPTION 'Er is al een actief seizoen.'; END IF;
 IF s.competition='ladder' THEN
 IF (SELECT count(*) FROM public.ladder_entries e JOIN public.club_players c ON c.id=e.player_id WHERE e.season_id=s.id AND e.active AND c.active)<2 THEN RAISE EXCEPTION 'Minstens twee actieve spelers vereist.'; END IF;
 ELSE
 IF NOT EXISTS(SELECT 1 FROM public.league_rounds WHERE season_id=s.id) THEN PERFORM public.generate_league_schedule(s.id); END IF;
 END IF;
 UPDATE public.competition_seasons SET status='active' WHERE id=s.id;
 INSERT INTO public.darts_admin_audit(admin_id,action,details) VALUES(auth.uid(),'competition_season_activated',jsonb_build_object('season_id',p_season_id));
 RETURN jsonb_build_object('success',true);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_update_competition_settings(p_competition text,p_settings jsonb,p_enabled boolean DEFAULT NULL) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $a$
DECLARE
k text; v jsonb; n integer;
BEGIN
 IF NOT public.is_darts_admin() THEN RAISE EXCEPTION 'Geen beheerdersrechten.'; END IF;
 PERFORM pg_advisory_xact_lock(827364293::bigint);
 IF p_settings IS NULL OR jsonb_typeof(p_settings)<>'object' THEN RAISE EXCEPTION 'Ongeldige instellingen.'; END IF;
 FOR k,v IN SELECT key,value FROM jsonb_each(p_settings) LOOP
 IF k IN ('double_out','automatic_pairing') THEN
 IF jsonb_typeof(v)<>'boolean' THEN RAISE EXCEPTION 'Boolean vereist: %',k; END IF;
 ELSIF k IN ('starting_score','best_of','round_days','max_rank_distance','season_weeks','promotion_count','relegation_count','win_points','loss_points','division_count','players_per_division') THEN
 IF jsonb_typeof(v)<>'number' OR v::text !~ '^[0-9]+$' THEN RAISE EXCEPTION 'Geheel getal vereist: %',k; END IF;
 n:=v::text::integer;
 IF NOT (CASE k WHEN 'starting_score' THEN n IN (301,501,701) WHEN 'best_of' THEN n BETWEEN 1 AND 99 AND n%2=1 WHEN 'round_days' THEN n BETWEEN 1 AND 365 WHEN 'max_rank_distance' THEN n BETWEEN 1 AND 128 WHEN 'season_weeks' THEN n BETWEEN 1 AND 104 WHEN 'promotion_count' THEN n BETWEEN 0 AND 32 WHEN 'relegation_count' THEN n BETWEEN 0 AND 32 WHEN 'win_points' THEN n BETWEEN 0 AND 100 WHEN 'loss_points' THEN n BETWEEN 0 AND 100 WHEN 'division_count' THEN n BETWEEN 1 AND 32 ELSE n BETWEEN 2 AND 128 END) THEN RAISE EXCEPTION 'Ongeldige waarde: %',k; END IF;
 ELSE RAISE EXCEPTION 'Onbekende instelling: %',k; END IF;
 END LOOP;
 UPDATE public.competition_settings SET settings=settings||p_settings,enabled=coalesce(p_enabled,enabled),updated_at=now() WHERE competition=p_competition;
 IF NOT FOUND THEN RAISE EXCEPTION 'Onbekende competitie.'; END IF;
 INSERT INTO public.darts_admin_audit(admin_id,action,details) VALUES(auth.uid(),'competition_settings_updated',jsonb_build_object('competition',p_competition,'patch',p_settings,'enabled',p_enabled));
 RETURN jsonb_build_object('success',true);
END;
$a$;


CREATE OR REPLACE FUNCTION public.ladder_optimal_plan(p_season_id uuid, p_round_id uuid, p_round_number integer)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $fn$
DECLARE
  positions integer[];
  edges jsonb;
  states jsonb := '{"0":{"score":[0,0,0,0,0],"plan":[]}}';
  nxt jsonb; st record; e jsonb; candidate jsonb; old jsonb;
  i integer; j integer; n integer; mask bigint; target bigint;
  score integer[]; oldscore integer[]; delta integer[]; k integer;
BEGIN
  SELECT array_agg(position_at_start ORDER BY position_at_start) INTO positions
  FROM public.ladder_round_players WHERE round_id=p_round_id AND status='available';
  n := coalesce(cardinality(positions),0);
  IF n=0 THEN RETURN '[]'::jsonb; END IF;
  SELECT coalesce(jsonb_agg(to_jsonb(q)), '[]'::jsonb) INTO edges FROM (
    SELECT c.position1, c.position2, c.previous_matches, c.rank_distance,
      array_position(positions,c.position1) AS i1, array_position(positions,c.position2) AS i2,
      CASE WHEN c.previous_matches=0 THEN 0 ELSE
        (dense_rank() OVER (ORDER BY c.last_played_at DESC NULLS LAST))::integer END AS age,
      (SELECT count(*)::integer FROM public.ladder_round_players rp JOIN public.ladder_rounds r ON r.id=rp.round_id
       WHERE r.season_id=p_season_id AND r.round_number=p_round_number-1 AND rp.status='bye'
       AND rp.player_id IN (c.player1_id,c.player2_id)) AS bye
    FROM public.ladder_pairing_candidates(p_season_id,p_round_id) c
  ) q;
  FOR i IN 1..n LOOP
    nxt := '{}'::jsonb;
    FOR st IN SELECT key,value FROM jsonb_each(states) LOOP
      mask := st.key::bigint;
      -- Skip current player, or consume an already paired player.
      target := mask >> 1;
      candidate := st.value;
      old := nxt -> target::text;
      IF old IS NULL OR ARRAY(SELECT x::integer FROM jsonb_array_elements_text(candidate->'score') x) > ARRAY(SELECT x::integer FROM jsonb_array_elements_text(old->'score') x) THEN
        nxt := jsonb_set(nxt,ARRAY[target::text],candidate,true);
      END IF;
      IF (mask & 1::bigint) <> 0 THEN CONTINUE; END IF;
      FOR e IN SELECT value FROM jsonb_array_elements(edges) WHERE (value->>'i1')::integer=i LOOP
        j := (e->>'i2')::integer;
        IF j-i>62 THEN RAISE EXCEPTION 'Rankingafstand te groot voor exacte optimalisatie.'; END IF;
        IF (mask & (1::bigint << (j-i))) <> 0 THEN CONTINUE; END IF;
        target := (mask | (1::bigint << (j-i))) >> 1;
        score := ARRAY(SELECT x::integer FROM jsonb_array_elements_text(st.value->'score') x);
        delta := ARRAY[1, CASE WHEN (e->>'previous_matches')::bigint=0 THEN 1 ELSE 0 END, (e->>'age')::integer, (e->>'bye')::integer, -(e->>'rank_distance')::integer];
        FOR k IN 1..5 LOOP score[k]:=score[k]+delta[k]; END LOOP;
        candidate := jsonb_build_object('score',to_jsonb(score),'plan',(st.value->'plan') || jsonb_build_array(jsonb_build_array((e->>'position1')::integer,(e->>'position2')::integer)));
        old := nxt -> target::text;
        IF old IS NULL OR score > ARRAY(SELECT x::integer FROM jsonb_array_elements_text(old->'score') x) THEN
          nxt := jsonb_set(nxt,ARRAY[target::text],candidate,true);
        END IF;
      END LOOP;
    END LOOP;
    states := nxt;
    IF (SELECT count(*) FROM jsonb_object_keys(states)) > 4096 THEN RAISE EXCEPTION 'Te veel koppelingsvarianten; verlaag maximale rankingafstand.'; END IF;
  END LOOP;
  RETURN states->'0'->'plan';
END;
$fn$;
REVOKE ALL ON FUNCTION public.ladder_optimal_plan(uuid,uuid,integer) FROM PUBLIC, anon, authenticated;

UPDATE public.competition_settings SET settings=settings-'max_players' WHERE competition='ladder';
UPDATE public.competition_seasons SET settings=settings-'max_players' WHERE competition='ladder' AND status IN ('draft','active');
COMMIT;
SELECT competition, settings FROM public.competition_settings WHERE competition='ladder';