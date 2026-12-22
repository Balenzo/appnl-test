-- C3B Stress: alle testwijzigingen worden teruggedraaid binnen een PL/pgSQL subtransactie.
-- Alleen uitvoeren als postgres in SQL Editor. Geen permanente objecten.
CREATE OR REPLACE FUNCTION pg_temp.c3b_stress_unlimited(p_count integer) RETURNS jsonb
LANGUAGE plpgsql AS $$
DECLARE
 s uuid; a uuid; p uuid[] := ARRAY[]::uuid[]; x uuid; i integer;
 r uuid; r2 uuid; m public.darts_matches%ROWTYPE; j jsonb;
 results jsonb := '[]'; ok boolean; err text; phase text := 'setup'; t0 timestamptz; ms numeric; n integer; k integer; expected integer; repeats integer; pending integer;
BEGIN
 BEGIN
  PERFORM pg_advisory_xact_lock(827364293::bigint);
  SELECT id INTO a FROM public.profiles WHERE role='admin' LIMIT 1;
  IF a IS NULL THEN RAISE EXCEPTION 'Geen bestaand adminprofiel'; END IF;
  PERFORM set_config('request.jwt.claim.sub',a::text,true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
  INSERT INTO public.competition_seasons(competition,name,start_date,end_date,settings)
  VALUES('ladder','C3B Stress-'||gen_random_uuid(),current_date,current_date+90,'{"round_days":14,"max_rank_distance":8,"starting_score":501,"best_of":9,"double_out":true}') RETURNING id INTO s;
  FOR i IN 1..p_count LOOP
   INSERT INTO public.club_players(first_name,last_name,display_name) VALUES('C3B Stress','Test '||i,'C3B Stress Test '||i) RETURNING id INTO x;
   p:=array_append(p,x);
  END LOOP;
  phase:='Inschrijvingen';
  FOR i IN 1..p_count LOOP PERFORM public.admin_save_ladder_entry(s,p[i],true); END LOOP;
  PERFORM public.admin_set_initial_ladder_ranking(s,p);
  IF EXISTS(SELECT 1 FROM public.competition_seasons WHERE competition='ladder' AND status='active') THEN RAISE EXCEPTION 'Actief ladderseizoen aanwezig; gebruik aparte testdatabase'; END IF;
  PERFORM public.admin_activate_darts_season(s);
  FOR k IN 1..2 LOOP
   phase:='Ronde '||k;
   expected:=p_count/2;
   IF k=2 THEN
    INSERT INTO public.club_players(first_name,last_name,display_name) VALUES('C3B Stress','Late','C3B Stress Late') RETURNING id INTO x;
    PERFORM public.admin_save_ladder_entry(s,x,true);
    results:=results||jsonb_build_object('test','Late inschrijving onderaan','passed',(SELECT position=p_count+1 FROM public.ladder_entries WHERE season_id=s AND player_id=x));
    results:=results||jsonb_build_object('test','Bestaande ranking behouden','passed',NOT EXISTS(SELECT 1 FROM unnest(p) WITH ORDINALITY u(id,ord) LEFT JOIN public.ladder_entries e ON e.season_id=s AND e.player_id=u.id WHERE e.position IS DISTINCT FROM u.ord::integer));
   END IF;
   t0:=clock_timestamp();
   j:=public.generate_ladder_round(s,current_date+(k-1)*14); r:=(j->>'round_id')::uuid;
   ms:=round((extract(epoch FROM clock_timestamp()-t0)*1000)::numeric,1);
   SELECT count(*) INTO n FROM public.darts_matches WHERE ladder_round_id=r;
   results:=results||jsonb_build_object('test',phase||' aantal wedstrijden','passed',n=expected,'details',n||' / '||expected||'; '||ms||' ms');
   results:=results||jsonb_build_object('test',phase||' snelheid (< 10 s)' ,'passed',ms<10000,'details',ms||' ms');
   results:=results||jsonb_build_object('test',phase||' unieke spelers en afstand','passed',NOT EXISTS(SELECT 1 FROM public.darts_matches WHERE ladder_round_id=r AND (abs(ladder_position1-ladder_position2)>8 OR player1_id=player2_id)) AND (SELECT count(*)=count(DISTINCT id) FROM (SELECT player1_id id FROM public.darts_matches WHERE ladder_round_id=r UNION ALL SELECT player2_id FROM public.darts_matches WHERE ladder_round_id=r) q));
   SELECT count(*) INTO repeats FROM public.darts_matches n WHERE n.ladder_round_id=r AND EXISTS(SELECT 1 FROM public.darts_matches o WHERE o.season_id=s AND o.ladder_round_id<>r AND o.status='completed' AND ((o.player1_id=n.player1_id AND o.player2_id=n.player2_id) OR (o.player1_id=n.player2_id AND o.player2_id=n.player1_id)));
   results:=results||jsonb_build_object('test',phase||' geen herhalingen (streefdoel)','passed',repeats=0,'details',repeats||' herhalingen; bij >0 alternatieven onderzoeken');
   IF k=2 THEN
    results:=results||jsonb_build_object('test','Late speler opgenomen in ronde','passed',EXISTS(SELECT 1 FROM public.ladder_round_players WHERE round_id=r AND player_id=x AND status IN ('paired','bye')));
   ELSE
    UPDATE public.darts_matches SET status='completed',player1_legs=5,player2_legs=2,winner_side=1,completed_at=now()+make_interval(days=>k*14),result_confirmed_at=now() WHERE ladder_round_id=r;
   END IF;
  END LOOP;
  SET CONSTRAINTS ALL IMMEDIATE;
  RAISE EXCEPTION USING ERRCODE='ZX001', MESSAGE='Stress rollback';
 EXCEPTION WHEN SQLSTATE 'ZX001' THEN NULL;
 WHEN OTHERS THEN results:=results||jsonb_build_object('test',phase,'passed',false,'details',SQLSTATE||': '||SQLERRM);
 END;
 RETURN results;
END $$;
-- Stresstest met 100 deelnemers.
SELECT t.test,t.passed,t.details FROM jsonb_to_recordset(pg_temp.c3b_stress_unlimited(100)) AS t(test text,passed boolean,details text);
