-- Bal Enzo Darts V7.10.18 – instelbare openingsuren voor de bordkalender
-- Vereist de bestaande V7.10 kalender/reservatie-tabellen en functies.
-- Bestaande reservaties en wedstrijdhistoriek worden niet verwijderd of aangepast.
BEGIN;

CREATE TABLE IF NOT EXISTS public.club_opening_hours (
  day_of_week smallint PRIMARY KEY CHECK (day_of_week BETWEEN 0 AND 6),
  is_open boolean NOT NULL DEFAULT true,
  opens_at time without time zone NOT NULL DEFAULT time '08:00',
  closes_at time without time zone NOT NULL DEFAULT time '01:00',
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  CONSTRAINT club_opening_hours_not_equal CHECK (NOT is_open OR opens_at <> closes_at)
);

-- Begininstelling behoudt het oude kalenderbereik tot de beheerder echte uren instelt.
INSERT INTO public.club_opening_hours(day_of_week,is_open,opens_at,closes_at)
SELECT d,true,time '08:00',time '01:00'
FROM generate_series(0,6) AS d
ON CONFLICT(day_of_week) DO NOTHING;

ALTER TABLE public.club_opening_hours ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.club_opening_hours FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.app_get_club_opening_hours()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE v_hours jsonb;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'day_of_week',day_of_week,
    'is_open',is_open,
    'opens_at',to_char(opens_at,'HH24:MI'),
    'closes_at',to_char(closes_at,'HH24:MI')
  ) ORDER BY day_of_week),'[]'::jsonb)
  INTO v_hours
  FROM public.club_opening_hours;
  RETURN jsonb_build_object('hours',v_hours);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_get_club_opening_hours()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  RETURN public.app_get_club_opening_hours();
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_save_club_opening_hours(p_hours jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE v_row jsonb; v_day integer; v_is_open boolean; v_open time; v_close time; v_count integer;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  IF p_hours IS NULL OR jsonb_typeof(p_hours)<>'array' THEN
    RAISE EXCEPTION 'Geef de openingsuren voor alle zeven weekdagen op.';
  END IF;
  IF jsonb_array_length(p_hours)<>7 THEN
    RAISE EXCEPTION 'Geef de openingsuren voor alle zeven weekdagen op.';
  END IF;
  SELECT count(DISTINCT (value->>'day_of_week')::integer)
  INTO v_count FROM jsonb_array_elements(p_hours) AS t(value);
  IF v_count<>7 OR EXISTS (
    SELECT 1 FROM jsonb_array_elements(p_hours) AS t(value)
    WHERE NOT (value ? 'day_of_week')
       OR (value->>'day_of_week')::integer NOT BETWEEN 0 AND 6
       OR NOT (value ? 'is_open')
       OR jsonb_typeof(value->'is_open')<>'boolean'
       OR nullif(value->>'opens_at','') IS NULL
       OR nullif(value->>'closes_at','') IS NULL
  ) THEN
    RAISE EXCEPTION 'Ongeldige openingsuren. Controleer alle dagen en tijdstippen.';
  END IF;

  FOR v_row IN SELECT value FROM jsonb_array_elements(p_hours) AS t(value) LOOP
    v_day := (v_row->>'day_of_week')::integer;
    v_is_open := (v_row->>'is_open')::boolean;
    v_open := (v_row->>'opens_at')::time;
    v_close := (v_row->>'closes_at')::time;
    IF v_is_open AND v_open=v_close THEN
      RAISE EXCEPTION 'Opening en sluiting mogen niet hetzelfde uur zijn (%).',
        CASE v_day WHEN 0 THEN 'zondag' WHEN 1 THEN 'maandag' WHEN 2 THEN 'dinsdag' WHEN 3 THEN 'woensdag' WHEN 4 THEN 'donderdag' WHEN 5 THEN 'vrijdag' ELSE 'zaterdag' END;
    END IF;
    INSERT INTO public.club_opening_hours(day_of_week,is_open,opens_at,closes_at,updated_at,updated_by)
    VALUES(v_day,v_is_open,v_open,v_close,now(),auth.uid())
    ON CONFLICT(day_of_week) DO UPDATE SET
      is_open=excluded.is_open,
      opens_at=excluded.opens_at,
      closes_at=excluded.closes_at,
      updated_at=now(),
      updated_by=auth.uid();
  END LOOP;

  INSERT INTO public.darts_admin_audit(admin_id,action,details)
  VALUES(auth.uid(),'club_opening_hours_updated',jsonb_build_object('hours',p_hours));
  RETURN public.app_get_club_opening_hours();
END;
$function$;

-- Server-side controle: reservaties moeten volledig binnen de openingsuren vallen.
-- Sluiting vroeger dan opening betekent dat de zaak na middernacht sluit.
CREATE OR REPLACE FUNCTION public.v7_assert_club_opening_hours(
  p_scheduled_at timestamptz,
  p_duration_minutes integer
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_start_local timestamp without time zone;
  v_end_local timestamp without time zone;
  v_start_date date;
  v_dow integer;
  v_prev_dow integer;
  v_open time;
  v_close time;
  v_is_open boolean;
  v_close_local timestamp without time zone;
BEGIN
  IF p_scheduled_at IS NULL OR p_duration_minutes IS NULL OR p_duration_minutes<=0 THEN
    RAISE EXCEPTION 'Ongeldig datum of speelduur.';
  END IF;
  v_start_local := p_scheduled_at AT TIME ZONE 'Europe/Brussels';
  v_end_local := (p_scheduled_at + make_interval(mins=>p_duration_minutes)) AT TIME ZONE 'Europe/Brussels';
  v_start_date := v_start_local::date;
  v_dow := extract(dow FROM v_start_local)::integer;
  v_prev_dow := (v_dow+6)%7;

  SELECT is_open,opens_at,closes_at INTO v_is_open,v_open,v_close
  FROM public.club_opening_hours WHERE day_of_week=v_dow;

  -- Normale openingsuren op dezelfde kalenderdag.
  IF coalesce(v_is_open,false) THEN
    IF v_close>v_open AND v_start_local::time>=v_open AND v_start_local::time<v_close THEN
      v_close_local := v_start_date + v_close;
    ELSIF v_close<v_open AND v_start_local::time>=v_open THEN
      v_close_local := (v_start_date+1) + v_close;
    END IF;
  END IF;

  -- Na-middernachtgedeelte van de openingsdag ervoor.
  IF v_close_local IS NULL THEN
    SELECT is_open,opens_at,closes_at INTO v_is_open,v_open,v_close
    FROM public.club_opening_hours WHERE day_of_week=v_prev_dow;
    IF coalesce(v_is_open,false) AND v_close<v_open AND v_start_local::time<v_close THEN
      v_close_local := v_start_date + v_close;
    END IF;
  END IF;

  IF v_close_local IS NULL THEN
    RAISE EXCEPTION 'Dit tijdstip valt buiten de openingsuren van Bal Enzo.';
  END IF;
  IF v_end_local>v_close_local THEN
    RAISE EXCEPTION 'Deze speelduur valt buiten de openingsuren. Kies een vroeger startuur of kortere speelduur.';
  END IF;
END;
$function$;

CREATE OR REPLACE FUNCTION public.v7_enforce_club_opening_hours()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  PERFORM public.v7_assert_club_opening_hours(NEW.scheduled_at,NEW.duration_minutes);
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS v7_reservation_request_opening_hours ON public.club_match_reservation_requests;
CREATE TRIGGER v7_reservation_request_opening_hours
BEFORE INSERT OR UPDATE OF scheduled_at,duration_minutes
ON public.club_match_reservation_requests
FOR EACH ROW EXECUTE FUNCTION public.v7_enforce_club_opening_hours();

DROP TRIGGER IF EXISTS v7_board_booking_opening_hours ON public.club_match_board_bookings;
CREATE TRIGGER v7_board_booking_opening_hours
BEFORE INSERT OR UPDATE OF scheduled_at,duration_minutes
ON public.club_match_board_bookings
FOR EACH ROW EXECUTE FUNCTION public.v7_enforce_club_opening_hours();


-- Haal de oude vaste venstercontrole uit create_board_reservation.
-- De nieuwe v7_assert_club_opening_hours-controle hierboven bepaalt vanaf nu de geldige uren.
DO $patch$
DECLARE
  v_definition text;
  v_old text := $old$
  IF (v_local_start >= time '01:00' AND v_local_start < time '08:00')
     OR v_local_start > time '23:00' OR v_finish_at > v_latest_finish THEN
    RAISE EXCEPTION 'Kies een startuur tussen 08:00 en 23:00 of 00:00 en eindig uiterlijk om 01:00.';
  END IF;
$old$;
BEGIN
  IF to_regprocedure('public.create_board_reservation(smallint,uuid,timestamp with time zone,integer)') IS NULL THEN
    RAISE EXCEPTION 'De bestaande create_board_reservation-functie werd niet gevonden. Controleer eerst de V7.10-kalendermigratie.';
  END IF;
  SELECT pg_get_functiondef('public.create_board_reservation(smallint,uuid,timestamp with time zone,integer)'::regprocedure)
  INTO v_definition;
  IF position(v_old IN v_definition)>0 THEN
    v_definition := replace(v_definition,v_old,$new$
  PERFORM public.v7_assert_club_opening_hours(p_scheduled_at,p_duration_minutes);
$new$);
    EXECUTE v_definition;
  END IF;
  -- Als de bestaande RPC al een andere uurcontrole heeft, blijven de triggers de bron van waarheid.
END;
$patch$;

REVOKE ALL ON FUNCTION public.app_get_club_opening_hours() FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.admin_get_club_opening_hours() FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.admin_save_club_opening_hours(jsonb) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.v7_assert_club_opening_hours(timestamptz,integer) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.v7_enforce_club_opening_hours() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.app_get_club_opening_hours() TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_get_club_opening_hours() TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_save_club_opening_hours(jsonb) TO authenticated;

NOTIFY pgrst,'reload schema';
COMMIT;
