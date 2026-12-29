-- Applied to the central Darts Supabase project for v0.10.10.
-- Adds preferred_sport to the existing player list RPC payload.
create or replace function public.app_get_messageable_players()
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_me uuid := auth.uid();
  v_result jsonb;
begin
  if v_me is null then
    raise exception 'Je moet ingelogd zijn.';
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'player_id', p.id,
        'player_name', coalesce(
          nullif(trim(p.display_name), ''),
          nullif(trim(concat_ws(' ', p.first_name, p.last_name)), ''),
          'Speler'
        ),
        'preferred_sport', case
          when p.preferred_sport in ('pool', 'darts') then p.preferred_sport
          else null
        end
      )
      order by coalesce(
        nullif(trim(p.display_name), ''),
        concat_ws(' ', p.first_name, p.last_name)
      )
    ),
    '[]'::jsonb
  )
  into v_result
  from public.profiles p
  where p.id <> v_me
    and p.id <> '3d873585-fa25-4951-84c2-3b586e7b90e1'::uuid;

  return v_result;
end;
$function$;
