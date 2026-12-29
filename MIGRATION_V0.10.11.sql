-- Applied to the central Darts Supabase project for v0.10.11.
-- Adds the other participant's preferred sport to the private-conversation RPC payload.
create or replace function public.app_get_player_conversations()
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_result jsonb;
begin
  if auth.uid() is null then
    raise exception 'Je moet ingelogd zijn.';
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', c.id,
        'peer_user_id', case when c.user_one_id = auth.uid() then c.user_two_id else c.user_one_id end,
        'peer_name', coalesce(nullif(trim(p.display_name), ''), nullif(trim(concat_ws(' ', p.first_name, p.last_name)), ''), 'Speler'),
        'peer_preferred_sport', case when p.preferred_sport in ('pool', 'darts') then p.preferred_sport else null end,
        'last_message', last_msg.body,
        'last_message_at', last_msg.created_at,
        'unread_count', coalesce(unread.total, 0)
      )
      order by coalesce(last_msg.created_at, c.created_at) desc
    ),
    '[]'::jsonb
  )
  into v_result
  from public.player_conversations c
  left join public.profiles p
    on p.id = case when c.user_one_id = auth.uid() then c.user_two_id else c.user_one_id end
  left join lateral (
    select m.body, m.created_at from public.player_messages m
    where m.conversation_id = c.id order by m.created_at desc limit 1
  ) last_msg on true
  left join lateral (
    select count(*) as total from public.player_messages m
    where m.conversation_id = c.id and m.sender_id <> auth.uid() and m.read_at is null
  ) unread on true
  where auth.uid() in (c.user_one_id, c.user_two_id);

  return v_result;
end;
$function$;
