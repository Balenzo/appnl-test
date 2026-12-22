-- Alleen uitvoeren als deze taken nog niet actief zijn in Supabase Cron.
-- De competitieprocedures rekenen data zelf in Europe/Brussels.
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE active AND command ILIKE '%run_ladder_scheduler%') THEN
    PERFORM cron.schedule('bal-enzo-ladder','5 * * * *','SELECT public.run_ladder_scheduler();');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE active AND command ILIKE '%run_league_scheduler%') THEN
    PERFORM cron.schedule('bal-enzo-league','10 * * * *','SELECT public.run_league_scheduler();');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE active AND command ILIKE '%release_expired_board_reservations%') THEN
    PERFORM cron.schedule('bal-enzo-bord-reserveringen','*/5 * * * *','SELECT public.release_expired_board_reservations();');
  END IF;
END;
$$;
