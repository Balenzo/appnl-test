-- V7.9-controle: alle tabellen en RPC's moeten TRUE/beschikbaar tonen.
select 'club_match_board_bookings' as onderdeel, to_regclass('public.club_match_board_bookings') is not null as beschikbaar
union all select 'board_blackouts', to_regclass('public.board_blackouts') is not null
union all select 'player_conversations', to_regclass('public.player_conversations') is not null
union all select 'player_messages', to_regclass('public.player_messages') is not null
union all select 'player_onboarding', to_regclass('public.player_onboarding') is not null;

select routine_name, specific_name
from information_schema.routines
where routine_schema='public'
  and routine_name in (
    'app_get_board_calendar','app_get_bookable_matches','create_board_reservation',
    'app_get_messageable_players','app_get_player_conversations',
    'app_start_player_conversation','app_mark_conversation_read'
  )
order by routine_name;

select board_number,name,active from public.dartboards order by board_number;
