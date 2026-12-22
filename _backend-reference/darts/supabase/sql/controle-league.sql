-- C3C League: SQL Editor, volledige query uitvoeren.
-- Alle fictieve gegevens worden teruggedraaid in een subtransactie.
CREATE OR REPLACE FUNCTION pg_temp.c3c_test() RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE
 s uuid; ns uuid; a uuid; d uuid; x uuid; p uuid[]; i int; k int; j jsonb;
 results jsonb:='[]'; phase text:='Setup'; ok boolean; err text;
BEGIN
 BEGIN
 PERFORM pg_advisory_xact_lock(827364293::bigint);
 IF EXISTS(SELECT 1 FROM public.competition_seasons WHERE competition='league' AND status='active') THEN RAISE EXCEPTION 'Actief League-seizoen aanwezig; test gestopt'; END IF;
 SELECT id INTO a FROM public.profiles WHERE role='admin' LIMIT 1;
 IF a IS NULL THEN RAISE EXCEPTION 'Geen adminprofiel'; END IF;
 PERFORM set_config('request.jwt.claim.sub',a::text,true);
 PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
 INSERT INTO public.competition_seasons(competition,name,start_date,end_date,settings) VALUES('league','C3C-'||gen_random_uuid(),current_date-98,current_date-1,'{"round_days":14,"starting_score":501,"best_of":9,"double_out":true,"win_points":2,"loss_points":0,"promotion_count":2,"relegation_count":2,"division_count":4,"players_per_division":8}') RETURNING id INTO s;
 phase:='Divisies en inschrijvingen';
 FOR k IN 1..4 LOOP
 j:=public.admin_save_league_division(s,k,'C3C Divisie '||k,8); d:=(j->>'division_id')::uuid;
 FOR i IN 1..8 LOOP
 INSERT INTO public.club_players(first_name,last_name,display_name) VALUES('C3C','Test '||k||'-'||i,'C3C Test '||k||'-'||i) RETURNING id INTO x;
 PERFORM public.admin_save_league_entry(s,x,d,true,i);
 END LOOP;
 END LOOP;
 results:=results||jsonb_build_object('test','Vier divisies van acht','passed',(SELECT count(*)=4 AND bool_and(n=8) FROM (SELECT count(*) n FROM public.league_entries WHERE season_id=s GROUP BY division_id) q));
 phase:='Activatie en kalender';
 PERFORM public.admin_activate_darts_season(s);
 results:=results||jsonb_build_object('test','112 wedstrijden','passed',(SELECT count(*)=112 FROM public.darts_matches WHERE season_id=s));
 results:=results||jsonb_build_object('test','Zeven rondes van 14 dagen','passed',(SELECT count(*)=7 AND bool_and(end_date-start_date=13) AND max(end_date)-min(start_date)=97 FROM public.league_rounds WHERE season_id=s));
 results:=results||jsonb_build_object('test','Iedere speler zeven wedstrijden','passed',(SELECT count(*)=32 AND bool_and(n=7) FROM (SELECT id,count(*) n FROM (SELECT player1_id id FROM public.darts_matches WHERE season_id=s UNION ALL SELECT player2_id FROM public.darts_matches WHERE season_id=s) z GROUP BY id) q));
 results:=results||jsonb_build_object('test','Geen dubbele tegenstanders','passed',NOT EXISTS(SELECT 1 FROM public.darts_matches WHERE season_id=s GROUP BY least(player1_id,player2_id),greatest(player1_id,player2_id) HAVING count(*)>1));
 results:=results||jsonb_build_object('test','Een wedstrijd per speler per ronde','passed',NOT EXISTS(SELECT 1 FROM (SELECT league_round_id,player1_id id FROM public.darts_matches WHERE season_id=s UNION ALL SELECT league_round_id,player2_id FROM public.darts_matches WHERE season_id=s) q GROUP BY league_round_id,id HAVING count(*)>1));
 results:=results||jsonb_build_object('test','Format en divisies','passed',NOT EXISTS(SELECT 1 FROM public.darts_matches m LEFT JOIN public.league_entries e ON e.season_id=s AND e.player_id=m.player1_id LEFT JOIN public.league_entries f ON f.season_id=s AND f.player_id=m.player2_id WHERE m.season_id=s AND (m.starting_score<>501 OR m.best_of<>9 OR NOT m.double_out OR m.player1_id=m.player2_id OR e.division_id IS DISTINCT FROM m.division_id OR f.division_id IS DISTINCT FROM m.division_id)));
 phase:='Afsluiting met open wedstrijden';
 ok:=false; err:='Geen fout'; BEGIN PERFORM public.admin_finish_league_season(s,'C3C onverwacht',current_date+1); EXCEPTION WHEN OTHERS THEN err:=SQLERRM; ok:=err='Er zijn nog openstaande wedstrijden.'; END;
 results:=results||jsonb_build_object('test','Open wedstrijden blokkeren afsluiting','passed',ok,'details',err);
 phase:='Gesimuleerde resultaten';
 -- Lagere seed wint altijd, zodat iedere divisie een unieke eindstand heeft.
 UPDATE public.darts_matches m SET status='completed',winner_side=CASE WHEN e.seed_position<f.seed_position THEN 1 ELSE 2 END,player1_legs=CASE WHEN e.seed_position<f.seed_position THEN 5 ELSE 2 END,player2_legs=CASE WHEN e.seed_position<f.seed_position THEN 2 ELSE 5 END,completed_at=now(),result_confirmed_at=now(),result_processed=true FROM public.league_entries e,public.league_entries f WHERE m.season_id=s AND e.season_id=s AND f.season_id=s AND e.player_id=m.player1_id AND f.player_id=m.player2_id;
 results:=results||jsonb_build_object('test','Punten en klassement','passed',(SELECT count(*)=32 AND bool_and(t.position=e.seed_position AND t.points=2*(8-e.seed_position) AND t.matches_played=7 AND t.leg_difference=3*(9-2*e.seed_position)) FROM public.league_divisions v CROSS JOIN LATERAL public.get_league_standings(v.id) t JOIN public.league_entries e ON e.season_id=s AND e.player_id=t.player_id WHERE v.season_id=s));
 phase:='Seizoensafsluiting';
 j:=public.admin_finish_league_season(s,'C3C vervolg-'||gen_random_uuid(),current_date+1); ns:=(j->>'new_season_id')::uuid;
 results:=results||jsonb_build_object('test','Zes promoties en zes degradaties','passed',coalesce((j->>'promoted')::int=6 AND (j->>'relegated')::int=6,false),'details',j::text);
 results:=results||jsonb_build_object('test','Juiste nieuwe divisies','passed',(SELECT count(*)=32 AND bool_and(n.division_number=CASE WHEN e.seed_position<=2 AND o.division_number>1 THEN o.division_number-1 WHEN e.seed_position>=7 AND o.division_number<4 THEN o.division_number+1 ELSE o.division_number END) FROM public.league_entries e JOIN public.league_divisions o ON o.id=e.division_id JOIN public.league_entries f ON f.season_id=ns AND f.player_id=e.player_id JOIN public.league_divisions n ON n.id=f.division_id WHERE e.season_id=s));
 results:=results||jsonb_build_object('test','Historiek en nieuw concept','passed',(SELECT count(*)=32 FROM public.league_final_standings WHERE season_id=s) AND EXISTS(SELECT 1 FROM public.competition_seasons WHERE id=s AND status='finished') AND EXISTS(SELECT 1 FROM public.competition_seasons WHERE id=ns AND status='draft' AND previous_season_id=s AND end_date-start_date=97));
 SET CONSTRAINTS ALL IMMEDIATE;
 RAISE EXCEPTION USING ERRCODE='ZX001',MESSAGE='C3C rollback';
 EXCEPTION WHEN SQLSTATE 'ZX001' THEN NULL;
 WHEN OTHERS THEN results:=results||jsonb_build_object('test',phase,'passed',false,'details',SQLSTATE||': '||SQLERRM);
 END;
 RETURN results;
END $$;
SELECT t.test,t.passed,t.details FROM jsonb_to_recordset(pg_temp.c3c_test()) AS t(test text,passed boolean,details text);
