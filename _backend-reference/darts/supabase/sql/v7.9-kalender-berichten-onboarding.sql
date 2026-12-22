-- Bal Enzo Darts V7.9
-- Nieuwe tabellen voor bordboekingen, privéberichten en onboarding.
-- Uitvoeren in Supabase SQL Editor vóór publicatie van de frontend.

create table if not exists public.board_blackouts (
  id uuid primary key default gen_random_uuid(),
  match_date date not null,
  club_name text not null check (club_name in ('Bull-Enzo','Barbruurs')),
  opponent_name text not null,
  division text,
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (match_date, club_name, opponent_name)
);

create table if not exists public.club_match_board_bookings (
  id uuid primary key default gen_random_uuid(),
  board_number smallint not null check (board_number in (1,2)),
  match_id uuid not null unique references public.darts_matches(id) on delete cascade,
  player1_id uuid not null references public.club_players(id) on delete restrict,
  player2_id uuid not null references public.club_players(id) on delete restrict,
  competition text not null check (competition in ('league','challenge')),
  scheduled_at timestamptz not null,
  duration_minutes integer not null default 90 check (duration_minutes in (60,90,120,150,180)),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  check (player1_id <> player2_id)
);
create index if not exists club_match_board_bookings_scheduled_idx on public.club_match_board_bookings(scheduled_at);
create index if not exists club_match_board_bookings_board_idx on public.club_match_board_bookings(board_number,scheduled_at);

alter table public.board_blackouts enable row level security;
alter table public.club_match_board_bookings enable row level security;
drop policy if exists board_blackouts_read_authenticated on public.board_blackouts;
create policy board_blackouts_read_authenticated on public.board_blackouts for select to authenticated using (true);
drop policy if exists board_blackouts_admin_write on public.board_blackouts;
create policy board_blackouts_admin_write on public.board_blackouts for all to authenticated
using (exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin'))
with check (exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin'));
drop policy if exists club_match_board_bookings_read_authenticated on public.club_match_board_bookings;
create policy club_match_board_bookings_read_authenticated on public.club_match_board_bookings for select to authenticated using (true);

create or replace function public.app_get_board_calendar(p_from date, p_to date)
returns jsonb language plpgsql security definer set search_path=public as $$
declare result jsonb;
begin
  if auth.uid() is null then raise exception 'Je moet ingelogd zijn.'; end if;
  select jsonb_build_object(
    'reservations', coalesce((select jsonb_agg(jsonb_build_object(
      'id',r.id,'board_number',r.board_number,'player1_id',r.player1_id,'player2_id',r.player2_id,
      'player1_name',coalesce(p1.display_name,p1.first_name||' '||p1.last_name),
      'player2_name',coalesce(p2.display_name,p2.first_name||' '||p2.last_name),
      'competition',r.competition,'scheduled_at',r.scheduled_at,'duration_minutes',r.duration_minutes
    ) order by r.scheduled_at) from public.club_match_board_bookings r
      join public.club_players p1 on p1.id=r.player1_id join public.club_players p2 on p2.id=r.player2_id
      where r.scheduled_at < (((p_to + 1)::timestamp) at time zone 'Europe/Brussels') and r.scheduled_at + make_interval(mins=>r.duration_minutes) > (p_from::timestamp at time zone 'Europe/Brussels')),'[]'::jsonb),
    'blackouts', coalesce((select jsonb_agg(jsonb_build_object('id',b.id,'match_date',b.match_date,'club_name',b.club_name,'opponent_name',b.opponent_name,'division',b.division))
      from public.board_blackouts b where b.match_date between p_from and p_to),'[]'::jsonb)
  ) into result;
  return result;
end $$;
revoke all on function public.app_get_board_calendar(date,date) from public, anon, authenticated;
grant execute on function public.app_get_board_calendar(date,date) to authenticated;

create or replace function public.app_get_bookable_matches()
returns jsonb language plpgsql security definer set search_path=public as $$
declare mine uuid; result jsonb;
begin
  if auth.uid() is null then raise exception 'Je moet ingelogd zijn.'; end if;
  select id into mine from public.club_players where profile_id=auth.uid() and active=true limit 1;
  if mine is null then raise exception 'Je account is nog niet gekoppeld aan een actief clubspelersprofiel.'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('id',m.id,'competition',m.competition,
    'player1_id',m.player1_id,'player2_id',m.player2_id,'player1_name',m.player1_name,
    'player2_name',m.player2_name,'scheduled_at',m.scheduled_at,'status',m.status)
    order by m.scheduled_at nulls last,m.id),'[]'::jsonb) into result
  from public.darts_matches m
  where m.competition in ('league','challenge') and m.status in ('scheduled','awaiting_start_confirmation')
    and mine in (m.player1_id,m.player2_id)
    and not exists(select 1 from public.club_match_board_bookings r where r.match_id=m.id);
  return result;
end $$;
revoke all on function public.app_get_bookable_matches() from public, anon, authenticated;
grant execute on function public.app_get_bookable_matches() to authenticated;

create or replace function public.create_board_reservation(
  p_board_number smallint, p_match_id uuid, p_scheduled_at timestamptz,
  p_duration_minutes integer default 90
) returns jsonb language plpgsql security definer set search_path=public as $$
declare mine uuid; finish_at timestamptz; local_date date; local_start time; latest_finish timestamptz; game public.darts_matches; created public.club_match_board_bookings;
begin
  if auth.uid() is null then raise exception 'Je moet ingelogd zijn.'; end if;
  if p_board_number not in (1,2) then raise exception 'Ongeldig dartbord.'; end if;
  if not exists(select 1 from public.dartboards where board_number=p_board_number and active=true) then raise exception 'Dit dartbord is niet actief.'; end if;
  if p_duration_minutes not in (60,90,120,150,180) then raise exception 'Ongeldige speelduur.'; end if;
  if p_scheduled_at <= now() then raise exception 'Kies een tijdstip in de toekomst.'; end if;
  select id into mine from public.club_players where profile_id=auth.uid() and active=true limit 1;
  if mine is null then raise exception 'Je account is nog niet gekoppeld aan een actief clubspelersprofiel.'; end if;
  select * into game from public.darts_matches where id=p_match_id for update;
  if game.id is null or game.competition not in ('league','challenge') or game.status not in ('scheduled','awaiting_start_confirmation') or game.board_id is not null then
    raise exception 'Deze League- of Challengewedstrijd kan niet worden ingepland.';
  end if;
  if mine not in (game.player1_id,game.player2_id) then raise exception 'Je bent geen speler in deze wedstrijd.'; end if;
  finish_at:=p_scheduled_at+make_interval(mins=>p_duration_minutes);
  local_date:=(p_scheduled_at at time zone 'Europe/Brussels')::date;
  local_start:=(p_scheduled_at at time zone 'Europe/Brussels')::time;
  latest_finish:=case when local_start < time '01:00' then (local_date::timestamp + time '01:00') at time zone 'Europe/Brussels' else ((local_date + 1)::timestamp + time '01:00') at time zone 'Europe/Brussels' end;
  -- Seriële controle per bord voorkomt dubbele boekingen bij gelijktijdige aanvragen.
  perform pg_advisory_xact_lock(hashtext('bal-enzo-board-'||p_board_number));
  if (local_start >= time '01:00' and local_start < time '08:00') or local_start > time '23:00' or finish_at > latest_finish then
    raise exception 'Kies een startuur tussen 08:00 en 23:00 of 00:00 en eindig uiterlijk om 01:00.';
  end if;
  perform pg_advisory_xact_lock(hashtext('bal-enzo-player-'||least(game.player1_id::text,game.player2_id::text)));
  perform pg_advisory_xact_lock(hashtext('bal-enzo-player-'||greatest(game.player1_id::text,game.player2_id::text)));
  if exists(select 1 from public.board_blackouts b where
    tstzrange((b.match_date::timestamp + time '20:00') at time zone 'Europe/Brussels',
              ((b.match_date + 1)::timestamp + time '01:00') at time zone 'Europe/Brussels','[)')
    && tstzrange(p_scheduled_at,finish_at,'[)')) then
    raise exception 'Beide dartborden zijn op dit tijdstip geblokkeerd voor een thuismatch.';
  end if;
  if exists(select 1 from public.club_match_board_bookings r where
      (r.board_number=p_board_number or r.player1_id in (game.player1_id,game.player2_id) or r.player2_id in (game.player1_id,game.player2_id))
      and tstzrange(r.scheduled_at,r.scheduled_at+make_interval(mins=>r.duration_minutes),'[)') && tstzrange(p_scheduled_at,finish_at,'[)')) then
    raise exception 'Dit bord of één van de spelers is op dat tijdstip al ingepland.';
  end if;
  if exists(select 1 from public.club_match_board_bookings r where r.match_id=p_match_id) then
    raise exception 'Deze wedstrijd heeft al een bordreservering.';
  end if;
  update public.darts_matches set scheduled_at=p_scheduled_at, board_id=(select id from public.dartboards where board_number=p_board_number and active=true limit 1) where id=p_match_id;
  insert into public.club_match_board_bookings(match_id,board_number,player1_id,player2_id,competition,scheduled_at,duration_minutes,created_by)
  values(p_match_id,p_board_number,game.player1_id,game.player2_id,game.competition,p_scheduled_at,p_duration_minutes,auth.uid()) returning * into created;
  return jsonb_build_object('success',true,'reservation_id',created.id);
end $$;
revoke all on function public.create_board_reservation(smallint,uuid,timestamptz,integer) from public, anon, authenticated;
grant execute on function public.create_board_reservation(smallint,uuid,timestamptz,integer) to authenticated;

create table if not exists public.player_conversations (
  id uuid primary key default gen_random_uuid(),
  user_one_id uuid not null references auth.users(id) on delete cascade,
  user_two_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  check (user_one_id < user_two_id),
  unique(user_one_id,user_two_id)
);
create table if not exists public.player_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.player_conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(trim(body)) between 1 and 2000),
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index if not exists player_messages_conversation_idx on public.player_messages(conversation_id,created_at);
alter table public.player_conversations enable row level security;
alter table public.player_messages enable row level security;
drop policy if exists player_conversations_participant_read on public.player_conversations;
create policy player_conversations_participant_read on public.player_conversations for select to authenticated using (auth.uid() in (user_one_id,user_two_id));
drop policy if exists player_messages_participant_read on public.player_messages;
create policy player_messages_participant_read on public.player_messages for select to authenticated using (exists(select 1 from public.player_conversations c where c.id=conversation_id and auth.uid() in(c.user_one_id,c.user_two_id)));
drop policy if exists player_messages_participant_insert on public.player_messages;
create policy player_messages_participant_insert on public.player_messages for insert to authenticated with check (sender_id=auth.uid() and exists(select 1 from public.player_conversations c where c.id=conversation_id and auth.uid() in(c.user_one_id,c.user_two_id)));

create or replace function public.app_start_player_conversation(p_other_player_id uuid)
returns uuid language plpgsql security definer set search_path=public as $$
declare me_player uuid; other_user uuid; me uuid:=auth.uid(); a uuid; b uuid; conversation uuid;
begin
 if me is null then raise exception 'Je moet ingelogd zijn.'; end if;
 select id into me_player from public.club_players where profile_id=me and active=true limit 1;
 select profile_id into other_user from public.club_players where id=p_other_player_id and active=true;
 if me_player is null or other_user is null or other_user=me then raise exception 'Ongeldige speler.'; end if;
 a:=least(me,other_user); b:=greatest(me,other_user);
 insert into public.player_conversations(user_one_id,user_two_id) values(a,b)
 on conflict(user_one_id,user_two_id) do update set user_one_id=excluded.user_one_id returning id into conversation;
 return conversation;
end $$;
revoke all on function public.app_start_player_conversation(uuid) from public, anon, authenticated;
grant execute on function public.app_start_player_conversation(uuid) to authenticated;

create or replace function public.app_get_messageable_players()
returns jsonb language plpgsql security definer set search_path=public as $$
declare mine uuid; result jsonb;
begin
 if auth.uid() is null then raise exception 'Je moet ingelogd zijn.'; end if;
 select id into mine from public.club_players where profile_id=auth.uid() and active=true limit 1;
 select coalesce(jsonb_agg(jsonb_build_object('player_id',c.id,'player_name',c.display_name) order by c.display_name),'[]'::jsonb)
 into result from public.club_players c where c.active=true and c.profile_id is not null and c.id<>mine;
 return result;
end $$;
revoke all on function public.app_get_messageable_players() from public, anon, authenticated;
grant execute on function public.app_get_messageable_players() to authenticated;

create or replace function public.app_get_player_conversations()
returns jsonb language plpgsql security definer set search_path=public as $$
declare result jsonb;
begin
 if auth.uid() is null then raise exception 'Je moet ingelogd zijn.'; end if;
 select coalesce(jsonb_agg(jsonb_build_object(
   'id',c.id,'peer_user_id',case when c.user_one_id=auth.uid() then c.user_two_id else c.user_one_id end,
   'peer_name',coalesce(cp.display_name,'Speler'),'last_message',last_msg.body,
   'last_message_at',last_msg.created_at,'unread_count',coalesce(unread.total,0)
 ) order by coalesce(last_msg.created_at,c.created_at) desc),'[]'::jsonb) into result
 from public.player_conversations c
 left join public.club_players cp on cp.profile_id=case when c.user_one_id=auth.uid() then c.user_two_id else c.user_one_id end
 left join lateral (select m.body,m.created_at from public.player_messages m where m.conversation_id=c.id order by m.created_at desc limit 1) last_msg on true
 left join lateral (select count(*) total from public.player_messages m where m.conversation_id=c.id and m.sender_id<>auth.uid() and m.read_at is null) unread on true
 where auth.uid() in(c.user_one_id,c.user_two_id);
 return result;
end $$;
revoke all on function public.app_get_player_conversations() from public, anon, authenticated;
grant execute on function public.app_get_player_conversations() to authenticated;

create or replace function public.app_mark_conversation_read(p_conversation_id uuid)
returns void language plpgsql security definer set search_path=public as $$
begin
 update public.player_messages set read_at=now() where conversation_id=p_conversation_id and sender_id<>auth.uid() and read_at is null
 and exists(select 1 from public.player_conversations c where c.id=p_conversation_id and auth.uid() in(c.user_one_id,c.user_two_id));
end $$;
revoke all on function public.app_mark_conversation_read(uuid) from public, anon, authenticated;
grant execute on function public.app_mark_conversation_read(uuid) to authenticated;

create table if not exists public.player_onboarding (
 user_id uuid primary key references auth.users(id) on delete cascade,
 completed_at timestamptz not null default now()
);
alter table public.player_onboarding enable row level security;
grant select,insert,update on public.player_onboarding to authenticated;
grant select,insert,update on public.board_blackouts to authenticated;
grant select,insert on public.player_messages to authenticated;
drop policy if exists player_onboarding_own_access on public.player_onboarding;
create policy player_onboarding_own_access on public.player_onboarding for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());

NOTIFY pgrst, 'reload schema';
