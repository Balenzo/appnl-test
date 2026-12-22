-- Bal Enzo Darts V7.10.5
-- Sta speelduur-opties van kalenderboekingen toe op 30, 60, 90 of 120 minuten.
-- De legacywaarden 150 en 180 blijven in de database toegestaan om bestaande
-- boekingen en eerder aangemaakte Challenge-voorstellen niet ongeldig te maken.
-- De frontend biedt vanaf V7.10.5 uitsluitend 30/60/90/120 minuten aan.
-- Vereist: V7.9, V7.10 en V7.10.3-migraties.
-- Uitvoeren als database-eigenaar via Supabase SQL Editor.

BEGIN;

DO $precheck$
BEGIN
  IF to_regclass('public.club_match_board_bookings') IS NULL THEN
    RAISE EXCEPTION 'V7.10.5 vereist public.club_match_board_bookings. Voer eerst V7.9 uit.';
  END IF;
  IF to_regclass('public.club_match_reservation_requests') IS NULL THEN
    RAISE EXCEPTION 'V7.10.5 vereist public.club_match_reservation_requests. Voer eerst V7.10 uit.';
  END IF;
  IF to_regclass('public.challenges') IS NULL THEN
    RAISE EXCEPTION 'Tabel public.challenges ontbreekt.';
  END IF;
  IF to_regprocedure('public.create_board_reservation(smallint,uuid,timestamp with time zone,integer)') IS NULL THEN
    RAISE EXCEPTION 'RPC create_board_reservation ontbreekt. Controleer de V7.10-migratie.';
  END IF;
  IF to_regprocedure('public.create_scheduled_challenge(uuid,smallint,timestamp with time zone,integer,integer,integer,boolean,text)') IS NULL THEN
    RAISE EXCEPTION 'RPC create_scheduled_challenge ontbreekt. Voer eerst V7.10.3 uit.';
  END IF;
END;
$precheck$;

-- Bestaande V7.9-/V7.10-checks verruimen. Historische 150/180-minutenrecords
-- blijven geldig; de frontend toont deze opties niet langer aan.
ALTER TABLE public.club_match_board_bookings
  DROP CONSTRAINT IF EXISTS club_match_board_bookings_duration_minutes_check;
ALTER TABLE public.club_match_board_bookings
  ADD CONSTRAINT club_match_board_bookings_duration_minutes_check
  CHECK (duration_minutes IN (30, 60, 90, 120, 150, 180));

ALTER TABLE public.club_match_reservation_requests
  DROP CONSTRAINT IF EXISTS club_match_reservation_requests_duration_minutes_check;
ALTER TABLE public.club_match_reservation_requests
  ADD CONSTRAINT club_match_reservation_requests_duration_minutes_check
  CHECK (duration_minutes IN (30, 60, 90, 120, 150, 180));

ALTER TABLE public.challenges
  DROP CONSTRAINT IF EXISTS challenges_proposed_duration_minutes_check;
ALTER TABLE public.challenges
  ADD CONSTRAINT challenges_proposed_duration_minutes_check
  CHECK (
    proposed_duration_minutes IS NULL
    OR proposed_duration_minutes IN (30, 60, 90, 120, 150, 180)
  );

-- De reserverings-RPC wordt hergebruikt voor zowel League als reeds aanvaarde
-- Challenges. Werk de toegestane minuten in de bestaande functie bij zonder
-- de bestaande beveiligingslogica, locks, validatie of grants te vervangen.
DO $patch_reservation_rpc$
DECLARE
  v_oid regprocedure := to_regprocedure(
    'public.create_board_reservation(smallint,uuid,timestamp with time zone,integer)'
  );
  v_definition text;
  v_updated text;
BEGIN
  v_definition := pg_get_functiondef(v_oid);
  v_updated := regexp_replace(
    v_definition,
    'NOT[[:space:]]+IN[[:space:]]*\([[:space:]]*60[[:space:]]*,[[:space:]]*90[[:space:]]*,[[:space:]]*120[[:space:]]*,[[:space:]]*150[[:space:]]*,[[:space:]]*180[[:space:]]*\)',
    'NOT IN (30, 60, 90, 120, 150, 180)',
    'g'
  );
  IF v_updated = v_definition THEN
    IF position('NOT IN (30, 60, 90, 120, 150, 180)' IN v_definition) = 0 THEN
      RAISE EXCEPTION 'De speelduurvalidatie van create_board_reservation kon niet herkend worden. Geen functie gewijzigd.';
    END IF;
  ELSE
    EXECUTE v_updated;
  END IF;
END;
$patch_reservation_rpc$;

-- De RPC voor een nieuwe Challenge controleert dezelfde speelduur afzonderlijk.
DO $patch_challenge_rpc$
DECLARE
  v_oid regprocedure := to_regprocedure(
    'public.create_scheduled_challenge(uuid,smallint,timestamp with time zone,integer,integer,integer,boolean,text)'
  );
  v_definition text;
  v_updated text;
BEGIN
  v_definition := pg_get_functiondef(v_oid);
  v_updated := regexp_replace(
    v_definition,
    'NOT[[:space:]]+IN[[:space:]]*\([[:space:]]*60[[:space:]]*,[[:space:]]*90[[:space:]]*,[[:space:]]*120[[:space:]]*,[[:space:]]*150[[:space:]]*,[[:space:]]*180[[:space:]]*\)',
    'NOT IN (30, 60, 90, 120, 150, 180)',
    'g'
  );
  IF v_updated = v_definition THEN
    IF position('NOT IN (30, 60, 90, 120, 150, 180)' IN v_definition) = 0 THEN
      RAISE EXCEPTION 'De speelduurvalidatie van create_scheduled_challenge kon niet herkend worden. Geen functie gewijzigd.';
    END IF;
  ELSE
    EXECUTE v_updated;
  END IF;
END;
$patch_challenge_rpc$;

COMMIT;
