-- Bal Enzo Darts V7.10.12
-- Privéberichten gebruiken app-accounts (profiles), niet langer club_players.
-- League-drafts worden correct aangemaakt met open zelfinschrijving.
-- Vereist dat V7.10.11 League Account Migratie al is uitgevoerd.
BEGIN;

-- Toegangsrechten voor bestaande chat-tabellen, met behoud van RLS-beveiliging.
GRANT SELECT ON public.player_conversations TO authenticated;
GRANT SELECT, INSERT ON public.player_messages TO authenticated;

-- Lijst met alle app-accounts die als gesprekspartner gekozen kunnen worden.
CREATE OR REPLACE FUNCTION public.app_get_messageable_players()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_me uuid := auth.uid();
  v_result jsonb;
BEGIN
  IF v_me IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'player_id',p.id,
    'player_name',coalesce(nullif(trim(p.display_name),''),nullif(trim(concat_ws(' ',p.first_name,p.last_name)),''),'Speler')
  ) ORDER BY coalesce(nullif(trim(p.display_name),''),concat_ws(' ',p.first_name,p.last_name))), '[]'::jsonb)
  INTO v_result
  FROM public.profiles p
  WHERE p.id <> v_me;
  RETURN v_result;
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_messageable_players() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_get_messageable_players() TO authenticated;

-- Start een gesprek rechtstreeks tussen twee app-accounts.
CREATE OR REPLACE FUNCTION public.app_start_player_conversation(p_other_player_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_me uuid := auth.uid();
  v_one uuid;
  v_two uuid;
  v_conversation uuid;
BEGIN
  IF v_me IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  IF p_other_player_id IS NULL OR p_other_player_id = v_me
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id=p_other_player_id) THEN
    RAISE EXCEPTION 'Ongeldige gesprekspartner.';
  END IF;
  v_one := least(v_me,p_other_player_id);
  v_two := greatest(v_me,p_other_player_id);
  INSERT INTO public.player_conversations(user_one_id,user_two_id)
  VALUES(v_one,v_two)
  ON CONFLICT(user_one_id,user_two_id) DO NOTHING;
  SELECT id INTO v_conversation
  FROM public.player_conversations
  WHERE user_one_id=v_one AND user_two_id=v_two;
  RETURN v_conversation;
END;
$function$;
REVOKE ALL ON FUNCTION public.app_start_player_conversation(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_start_player_conversation(uuid) TO authenticated;

-- Toon de naam uit het app-profiel, ook als iemand geen clubspelersprofiel heeft.
CREATE OR REPLACE FUNCTION public.app_get_player_conversations()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE v_result jsonb;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Je moet ingelogd zijn.'; END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'id',c.id,
    'peer_user_id',CASE WHEN c.user_one_id=auth.uid() THEN c.user_two_id ELSE c.user_one_id END,
    'peer_name',coalesce(nullif(trim(p.display_name),''),nullif(trim(concat_ws(' ',p.first_name,p.last_name)),''),'Speler'),
    'last_message',last_msg.body,
    'last_message_at',last_msg.created_at,
    'unread_count',coalesce(unread.total,0)
  ) ORDER BY coalesce(last_msg.created_at,c.created_at) DESC),'[]'::jsonb)
  INTO v_result
  FROM public.player_conversations c
  LEFT JOIN public.profiles p
    ON p.id=CASE WHEN c.user_one_id=auth.uid() THEN c.user_two_id ELSE c.user_one_id END
  LEFT JOIN LATERAL (
    SELECT m.body,m.created_at FROM public.player_messages m
    WHERE m.conversation_id=c.id ORDER BY m.created_at DESC LIMIT 1
  ) last_msg ON true
  LEFT JOIN LATERAL (
    SELECT count(*) AS total FROM public.player_messages m
    WHERE m.conversation_id=c.id AND m.sender_id<>auth.uid() AND m.read_at IS NULL
  ) unread ON true
  WHERE auth.uid() IN(c.user_one_id,c.user_two_id);
  RETURN v_result;
END;
$function$;
REVOKE ALL ON FUNCTION public.app_get_player_conversations() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_get_player_conversations() TO authenticated;

-- Nieuwe League-seizoenen die via het beheerpaneel worden aangemaakt,
-- worden meteen gemarkeerd voor zelfinschrijving. De bestaande adminfunctie
-- blijft verantwoordelijk voor het aanmaken van het draft-season-record.
CREATE OR REPLACE FUNCTION public.admin_create_signup_season(
  p_competition text,
  p_name text,
  p_start_date date,
  p_end_date date DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE v_result jsonb; v_season_id uuid;
BEGIN
  IF auth.uid() IS NULL OR NOT coalesce(public.is_darts_admin(),false) THEN
    RAISE EXCEPTION 'Geen beheerdersrechten.';
  END IF;
  IF p_competition IS DISTINCT FROM 'league' THEN
    RAISE EXCEPTION 'Deze functie is bedoeld voor de Bal Enzo League.';
  END IF;
  v_result := public.admin_create_darts_season(p_competition,p_name,p_start_date,p_end_date);
  v_season_id := (v_result->>'season_id')::uuid;
  IF v_season_id IS NULL THEN RAISE EXCEPTION 'Het League-concept kon niet worden aangemaakt.'; END IF;
  INSERT INTO public.self_signup_seasons(season_id) VALUES(v_season_id)
  ON CONFLICT(season_id) DO NOTHING;
  RETURN v_result;
END;
$function$;
REVOKE ALL ON FUNCTION public.admin_create_signup_season(text,text,date,date) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_create_signup_season(text,text,date,date) TO authenticated;

NOTIFY pgrst,'reload schema';
COMMIT;
