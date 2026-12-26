-- Guild Roster: tables and row rules for Supabase.
-- Run once in your Supabase project: SQL Editor > New query > paste all of this > Run.
-- The row rules below are the real security: the website only asks, the database decides.
--
-- Who can do what:
--   Anyone (not signed in): read the guild, ranks, approved members, their characters, availability, events, sign-ups.
--   A signed-in member: edit their own profile, characters and week; sign up for events once approved.
--   An officer (a rank marked officer): everything above for anyone, plus approve people, ranks, events, officer notes.
-- New Discord sign-ins get a member row with no rank: "Waiting for approval" until an officer gives them one.

create extension if not exists pgcrypto;

-- ---------- Tables ----------

create table if not exists public.guild (
  id int primary key default 1 check (id = 1),
  name text not null default 'Fantasy Force',
  region text not null default 'us' check (region in ('us', 'eu', 'kr', 'tw')),
  ruleset text not null default 'RP-PvP', -- WoW Forever: one mega-realm per ruleset and region
  faction text not null default 'horde' check (faction in ('', 'horde', 'alliance')),
  about text not null default '',
  rules text not null default '',
  loot_policy text not null default '',
  links jsonb not null default '[]' -- [{title, url, note}]
);
insert into public.guild (id) values (1) on conflict do nothing;

create table if not exists public.ranks (
  id serial primary key,
  name text not null,
  sort int not null default 0,
  is_officer boolean not null default false
);
insert into public.ranks (name, sort, is_officer)
select * from (values ('Guild Master', 0, true), ('Officer', 1, true), ('Raider', 2, false), ('Member', 3, false), ('Trial', 4, false)) v
where not exists (select 1 from public.ranks);

create table if not exists public.members (
  id uuid primary key references auth.users on delete cascade,
  display_name text not null default '',
  discord_name text not null default '',
  avatar_url text,
  rank_id int references public.ranks on delete set null,
  timezone text not null default 'UTC',
  joined_at date not null default current_date,
  about text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.characters (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members on delete cascade,
  name text not null check (length(name) between 1 and 48), -- Forever has first and last names
  race text not null default '',
  class_id text not null,
  spec text not null,
  role text not null check (role in ('tank', 'healer', 'dps')),
  is_main boolean not null default false,
  level int check (level between 1 and 60),
  professions jsonb not null default '[]', -- [{name, skill, max}], from the addon or by hand
  note text not null default ''
);
create index if not exists characters_member on public.characters (member_id);

create table if not exists public.availability (
  member_id uuid primary key references public.members on delete cascade,
  slots smallint[] not null default '{}' -- UTC hour of the week, 0 = Monday 00:00 UTC
);

create table if not exists public.officer_notes (
  member_id uuid primary key references public.members on delete cascade,
  note text not null default '',
  updated_at timestamptz not null default now()
);

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  starts_at timestamptz not null,
  duration_minutes int not null default 180,
  description text not null default '',
  need_tank int not null default 2,
  need_healer int not null default 4,
  need_dps int not null default 14,
  created_by uuid references public.members on delete set null default auth.uid()
);

-- The in-game guild list, as an officer's addon last recorded it (one row). Public notes only: the addon never records officer notes.
create table if not exists public.ingame_roster (
  id int primary key default 1 check (id = 1),
  updated_at timestamptz not null default now(),
  recorded_by text not null default '',
  members jsonb not null default '[]' -- [{name, rank, rank_index, level, class_id, note, online, last_online_days}]
);

-- The guild bank (or the bank alt's bags and bank), as an officer's addon last recorded it (one row).
create table if not exists public.guild_bank (
  id int primary key default 1 check (id = 1),
  source text not null default 'alt' check (source in ('guild', 'alt')),
  updated_at timestamptz not null default now(),
  recorded_by text not null default '',
  money bigint, -- copper
  tabs jsonb not null default '[]' -- [{name, items: [{id, name, count, quality}]}]
);

-- Raid nights from the addon: one row per zone and date; a second recording of the same night is joined on import.
create table if not exists public.raids (
  key text primary key, -- "Molten Core 2026-11-10"
  zone text not null,
  started_at timestamptz not null,
  ended_at timestamptz not null,
  recorded_by text not null default '',
  attendees jsonb not null default '[]', -- character names
  bosses jsonb not null default '[]', -- [{name, killed_at, attendees}]
  loot jsonb not null default '[]' -- [{item_id, name, quality, to, at, boss}]
);

create table if not exists public.signups (
  event_id uuid not null references public.events on delete cascade,
  member_id uuid not null references public.members on delete cascade,
  character_id uuid not null references public.characters on delete cascade,
  role text not null check (role in ('tank', 'healer', 'dps')),
  status text not null check (status in ('in', 'maybe', 'out')),
  comment text not null default '',
  primary key (event_id, member_id)
);

-- ---------- Helpers ----------

create or replace function public.is_officer() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from members m join ranks r on r.id = m.rank_id where m.id = auth.uid() and r.is_officer)
$$;

create or replace function public.is_approved(who uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from members where id = who and rank_id is not null)
$$;

-- A new Discord sign-in becomes a member waiting for approval, named from their Discord profile.
create or replace function public.on_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into members (id, display_name, discord_name, avatar_url)
  values (
    new.id,
    coalesce(new.raw_user_meta_data #>> '{custom_claims,global_name}', new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name', 'New member'),
    coalesce(new.raw_user_meta_data ->> 'name', new.raw_user_meta_data ->> 'full_name', ''),
    new.raw_user_meta_data ->> 'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.on_new_user();

-- Members may edit their own profile, but only officers change a rank or a join date, and nobody their own rank.
create or replace function public.guard_member_update() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if; -- the SQL Editor (the project owner) may change anything
  if not public.is_officer() or new.id = auth.uid() then
    new.rank_id := old.rank_id;
    if not public.is_officer() then new.joined_at := old.joined_at; end if;
  end if;
  new.discord_name := old.discord_name;
  return new;
end $$;
drop trigger if exists guard_member_update on public.members;
create trigger guard_member_update before update on public.members for each row execute function public.guard_member_update();

create or replace function public.touch_officer_note() returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;
drop trigger if exists touch_officer_note on public.officer_notes;
create trigger touch_officer_note before insert or update on public.officer_notes for each row execute function public.touch_officer_note();

-- Officers remove a member (and their sign-in) in one step.
create or replace function public.remove_member(target uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_officer() then raise exception 'Only officers can remove members'; end if;
  if target = auth.uid() then raise exception 'You can''t remove yourself'; end if;
  delete from auth.users where id = target;
end $$;

-- ---------- Row rules ----------

alter table public.guild enable row level security;
alter table public.ranks enable row level security;
alter table public.members enable row level security;
alter table public.characters enable row level security;
alter table public.availability enable row level security;
alter table public.officer_notes enable row level security;
alter table public.events enable row level security;
alter table public.signups enable row level security;
alter table public.ingame_roster enable row level security;
alter table public.guild_bank enable row level security;
alter table public.raids enable row level security;

grant usage on schema public to anon, authenticated;
grant select on public.guild, public.ranks, public.members, public.characters, public.availability, public.events, public.signups to anon, authenticated;
grant insert, update, delete on public.guild, public.ranks, public.members, public.characters, public.availability,
  public.officer_notes, public.events, public.signups to authenticated;
grant select on public.officer_notes to authenticated;
grant select, insert, update on public.ingame_roster to authenticated;
grant select, insert, update, delete on public.guild_bank, public.raids to authenticated;
grant usage, select on sequence public.ranks_id_seq to authenticated;
grant execute on function public.remove_member(uuid) to authenticated;

-- Guild settings and ranks: everyone reads, officers change.
drop policy if exists "read guild" on public.guild;
create policy "read guild" on public.guild for select using (true);
drop policy if exists "officers edit guild" on public.guild;
create policy "officers edit guild" on public.guild for update using (public.is_officer());

drop policy if exists "read ranks" on public.ranks;
create policy "read ranks" on public.ranks for select using (true);
drop policy if exists "officers edit ranks" on public.ranks;
create policy "officers edit ranks" on public.ranks for all using (public.is_officer()) with check (public.is_officer());

-- Members: approved ones are public; you always see yourself; officers see everyone.
drop policy if exists "read members" on public.members;
create policy "read members" on public.members for select using (rank_id is not null or id = auth.uid() or public.is_officer());
drop policy if exists "edit own or officer" on public.members;
create policy "edit own or officer" on public.members for update using (id = auth.uid() or public.is_officer());

-- Characters and availability follow their member.
drop policy if exists "read characters" on public.characters;
create policy "read characters" on public.characters for select
  using (public.is_approved(member_id) or member_id = auth.uid() or public.is_officer());
drop policy if exists "write own characters" on public.characters;
create policy "write own characters" on public.characters for all
  using (member_id = auth.uid() or public.is_officer()) with check (member_id = auth.uid() or public.is_officer());

drop policy if exists "read availability" on public.availability;
create policy "read availability" on public.availability for select
  using (public.is_approved(member_id) or member_id = auth.uid() or public.is_officer());
drop policy if exists "write own availability" on public.availability;
create policy "write own availability" on public.availability for all
  using (member_id = auth.uid() or public.is_officer()) with check (member_id = auth.uid() or public.is_officer());

-- Officer notes: officers only, both ways.
drop policy if exists "officers only" on public.officer_notes;
create policy "officers only" on public.officer_notes for all using (public.is_officer()) with check (public.is_officer());

-- In-game guild list: approved members read it (it carries public notes and last-online), officers bring it in.
drop policy if exists "members read ingame" on public.ingame_roster;
create policy "members read ingame" on public.ingame_roster for select using (public.is_approved(auth.uid()));
drop policy if exists "officers write ingame" on public.ingame_roster;
create policy "officers write ingame" on public.ingame_roster for all using (public.is_officer()) with check (public.is_officer());

-- Guild bank and raids: approved members read, officers bring them in.
drop policy if exists "members read bank" on public.guild_bank;
create policy "members read bank" on public.guild_bank for select using (public.is_approved(auth.uid()));
drop policy if exists "officers write bank" on public.guild_bank;
create policy "officers write bank" on public.guild_bank for all using (public.is_officer()) with check (public.is_officer());
drop policy if exists "members read raids" on public.raids;
create policy "members read raids" on public.raids for select using (public.is_approved(auth.uid()));
drop policy if exists "officers write raids" on public.raids;
create policy "officers write raids" on public.raids for all using (public.is_officer()) with check (public.is_officer());

-- Events: everyone reads, officers post.
drop policy if exists "read events" on public.events;
create policy "read events" on public.events for select using (true);
drop policy if exists "officers edit events" on public.events;
create policy "officers edit events" on public.events for all using (public.is_officer()) with check (public.is_officer());

-- Sign-ups: everyone reads; approved members sign themselves up with their own character; officers fix anyone's.
drop policy if exists "read signups" on public.signups;
create policy "read signups" on public.signups for select using (true);
drop policy if exists "sign up self" on public.signups;
create policy "sign up self" on public.signups for all
  using (member_id = auth.uid() or public.is_officer())
  with check (
    public.is_officer()
    or (member_id = auth.uid() and public.is_approved(auth.uid())
        and exists (select 1 from public.characters c where c.id = character_id and c.member_id = auth.uid()))
  );

-- ---------- Discord bot ----------
-- Each event gets one post in a Discord channel with sign-up buttons, kept up to date, and a reminder
-- reply before it starts. Each kill-on-sight mark made on the site is broadcast too. The Edge Functions in
-- supabase/functions talk to Discord; the triggers and the cron job below tell them when, through pg_net.
-- Until discord_state.functions_url is set nothing calls out, and nothing here can stop a save on the site.

create extension if not exists pg_net with schema extensions;
create extension if not exists pg_cron with schema pg_catalog;

alter table public.events add column if not exists discord_message_id text; -- the event's post in the channel
alter table public.events add column if not exists discord_reminded_at timestamptz; -- when its reminder went out

-- The bot's settings (one row). No row rules: only the functions' service key and the SQL Editor read it.
create table if not exists public.discord_state (
  id int primary key default 1 check (id = 1),
  functions_url text, -- 'https://<project>.supabase.co/functions/v1'; empty: Discord is off
  hook_secret text not null default replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''), -- the trigger's password
  reminder_minutes int not null default 60 check (reminder_minutes between 5 and 1440), -- how long before the start
  refresh_gap_seconds int not null default 5 check (refresh_gap_seconds between 1 and 60) -- at most one edit per event this often
);
insert into public.discord_state (id) values (1) on conflict do nothing;

-- Per event: when its post was last brought up to date, and whether a refresh waits its turn (discord_claim_sync).
create table if not exists public.discord_sync (
  event_id uuid primary key references public.events on delete cascade,
  synced_at timestamptz,
  busy_until timestamptz,
  pending_since timestamptz,
  pending_post boolean not null default false
);

alter table public.discord_state enable row level security;
alter table public.discord_sync enable row level security;
revoke all on public.discord_state, public.discord_sync from anon, authenticated;

-- Calls the discord-announce function, after this change is saved (pg_net sends once the transaction commits).
create or replace function public.discord_call(payload jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare s public.discord_state;
begin
  select * into s from public.discord_state where id = 1;
  if coalesce(s.functions_url, '') = '' then return; end if;
  perform net.http_post(
    url := rtrim(s.functions_url, '/') || '/discord-announce',
    body := payload,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-hook-secret', s.hook_secret),
    timeout_milliseconds := 10000);
exception when others then
  raise warning 'Discord call failed: %', sqlerrm; -- Discord never stops a save
end $$;

-- An event posted, edited (what the post shows) or deleted on the site.
create or replace function public.discord_on_event() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'DELETE' then
    if old.discord_message_id is not null then
      perform public.discord_call(jsonb_build_object('kind', 'delete', 'message_id', old.discord_message_id));
    end if;
    return old;
  end if;
  perform public.discord_call(jsonb_build_object('kind', 'event', 'event_id', new.id));
  return new;
end $$;
drop trigger if exists discord_event_posted_or_deleted on public.events;
create trigger discord_event_posted_or_deleted after insert or delete on public.events
  for each row execute function public.discord_on_event();
drop trigger if exists discord_event_edited on public.events;
create trigger discord_event_edited after update on public.events for each row
  when ((old.title, old.starts_at, old.duration_minutes, old.description, old.need_tank, old.need_healer, old.need_dps)
        is distinct from (new.title, new.starts_at, new.duration_minutes, new.description, new.need_tank, new.need_healer, new.need_dps))
  execute function public.discord_on_event();

-- A new start time earns a new reminder.
create or replace function public.discord_event_moved() returns trigger language plpgsql as $$
begin
  if new.starts_at is distinct from old.starts_at then new.discord_reminded_at := null; end if;
  return new;
end $$;
drop trigger if exists discord_event_moved on public.events;
create trigger discord_event_moved before update on public.events for each row execute function public.discord_event_moved();

-- A sign-up changed (on the site or by a button): refresh the post's counts, if it has a post.
create or replace function public.discord_on_signup() returns trigger
language plpgsql security definer set search_path = public as $$
declare eid uuid;
begin
  if tg_op = 'DELETE' then eid := old.event_id; else eid := new.event_id; end if;
  if exists (select 1 from public.events where id = eid and discord_message_id is not null) then
    perform public.discord_call(jsonb_build_object('kind', 'counts', 'event_id', eid));
  end if;
  return null;
end $$;
drop trigger if exists discord_signup_changed on public.signups;
create trigger discord_signup_changed after insert or update or delete on public.signups
  for each row execute function public.discord_on_signup();

-- ----- Kill on sight -----
-- The guild's kill-on-sight list on the site (the addon keeps its own in game; each post says how to add the
-- mark there). Members mark enemy players and anyone in the guild may change or clear a mark, as in the
-- addon; the marker or an officer may delete one. Each mark is broadcast to Discord and its post follows it.

create table if not exists public.kos (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 2 and 48),
  level int check (level between 1 and 63),
  race text not null default '' check (char_length(race) <= 20), -- the site's race id
  class_id text not null default '' check (char_length(class_id) <= 20),
  guild text not null default '' check (char_length(guild) <= 48),
  zone text not null default '' check (char_length(zone) <= 80), -- where they were last seen
  reason text not null default '' check (char_length(reason) <= 500),
  danger int not null default 2 check (danger between 1 and 3), -- 1 pest, 2 menace, 3 public enemy
  created_by uuid default auth.uid() references public.members on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(), -- what the post shows last changed
  cleared_at timestamptz,
  cleared_by uuid references public.members on delete set null,
  discord_message_id text, -- its post
  discord_posting_at timestamptz -- a post on its way (discord_claim_kos_post)
);
create unique index if not exists kos_one_active_mark on public.kos (lower(name)) where cleared_at is null;
-- A mark is a contract filed by whoever made it, with a bounty if they offer one: gold for each kill, theirs to pay.
alter table public.kos add column if not exists bounty int not null default 0 check (bounty between 0 and 100000);

alter table public.kos enable row level security;
drop policy if exists "members read kos" on public.kos;
create policy "members read kos" on public.kos for select using (public.is_approved(auth.uid()));
drop policy if exists "members mark kos" on public.kos;
create policy "members mark kos" on public.kos for insert with check (public.is_approved(auth.uid()) and created_by = auth.uid());
drop policy if exists "members change kos" on public.kos;
create policy "members change kos" on public.kos for update using (public.is_approved(auth.uid())) with check (public.is_approved(auth.uid()));
drop policy if exists "marker or officer deletes kos" on public.kos;
create policy "marker or officer deletes kos" on public.kos for delete using (created_by = auth.uid() or public.is_officer());
-- The site writes only what a person types; who, when and the Discord columns are the database's.
revoke insert, update on public.kos from anon, authenticated;
grant insert (name, level, race, class_id, guild, zone, reason, danger, bounty) on public.kos to authenticated;
grant update (name, level, race, class_id, guild, zone, reason, danger, bounty, cleared_at) on public.kos to authenticated;

-- Tidies the name, stamps a clear with who and when (a clear can't be undone: mark them again instead), and
-- moves updated_at when anything the post shows changes, which is what sends the edit.
create or replace function public.kos_stamp() returns trigger language plpgsql set search_path = public as $$
begin
  new.name := btrim(regexp_replace(new.name, '\s+', ' ', 'g'));
  if tg_op = 'INSERT' then
    new.created_at := now(); new.updated_at := now(); new.cleared_at := null; new.cleared_by := null;
    return new;
  end if;
  if old.cleared_at is not null then
    new.cleared_at := old.cleared_at; new.cleared_by := old.cleared_by;
  elsif new.cleared_at is not null then
    new.cleared_at := now(); new.cleared_by := auth.uid();
  else
    new.cleared_by := null;
  end if;
  if (old.name, old.level, old.race, old.class_id, old.guild, old.zone, old.reason, old.danger, old.bounty, old.cleared_at)
     is distinct from (new.name, new.level, new.race, new.class_id, new.guild, new.zone, new.reason, new.danger, new.bounty, new.cleared_at) then
    new.updated_at := now();
  else
    new.updated_at := old.updated_at;
  end if;
  return new;
end $$;
drop trigger if exists kos_stamp on public.kos;
create trigger kos_stamp before insert or update on public.kos for each row execute function public.kos_stamp();

-- A mark made, changed, cleared or deleted on the site.
create or replace function public.discord_on_kos() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'DELETE' then
    if old.discord_message_id is not null then
      perform public.discord_call(jsonb_build_object('kind', 'kos_delete', 'message_id', old.discord_message_id));
    end if;
    return old;
  end if;
  perform public.discord_call(jsonb_build_object('kind', 'kos', 'kos_id', new.id));
  return new;
end $$;
drop trigger if exists discord_kos_marked_or_deleted on public.kos;
create trigger discord_kos_marked_or_deleted after insert or delete on public.kos
  for each row execute function public.discord_on_kos();
drop trigger if exists discord_kos_changed on public.kos;
create trigger discord_kos_changed after update on public.kos for each row
  when (old.updated_at is distinct from new.updated_at) execute function public.discord_on_kos();

-- Kills of a marked player, logged on the site or with the "I killed them" button on its post. The post keeps
-- count, and the bot tells whoever filed the contract. A logged kill can be taken back by its killer or an officer.
-- A group kill is one kill: whoever logs it names who else was there (party), and others join it themselves.
create table if not exists public.kos_kills (
  id uuid primary key default gen_random_uuid(),
  kos_id uuid not null references public.kos on delete cascade,
  killer_id uuid default auth.uid() references public.members on delete set null,
  killed_at timestamptz not null default now(),
  zone text not null default '' check (char_length(zone) <= 80), -- where
  note text not null default '' check (char_length(note) <= 200)
);
create index if not exists kos_kills_by_mark on public.kos_kills (kos_id, killed_at);
alter table public.kos_kills add column if not exists party uuid[] not null default '{}'; -- who else was in on it (members)
alter table public.kos_kills add column if not exists discord_message_id text; -- its announcement

alter table public.kos_kills enable row level security;
drop policy if exists "members read kos kills" on public.kos_kills;
create policy "members read kos kills" on public.kos_kills for select using (public.is_approved(auth.uid()));
drop policy if exists "members log kos kills" on public.kos_kills;
create policy "members log kos kills" on public.kos_kills for insert with check (public.is_approved(auth.uid()) and killer_id = auth.uid());
drop policy if exists "killer or officer deletes kos kills" on public.kos_kills;
create policy "killer or officer deletes kos kills" on public.kos_kills for delete using (killer_id = auth.uid() or public.is_officer());
revoke insert, update on public.kos_kills from anon, authenticated;
grant insert (kos_id, zone, note, party) on public.kos_kills to authenticated;

-- Who else was in on a kill: approved members, each once, not the one who logged it, at most 40.
create or replace function public.kos_party_clean(p_party uuid[], p_killer uuid) returns uuid[]
language sql stable security definer set search_path = public as $$
  select coalesce(array_agg(s.p order by s.p), '{}') from (
    select distinct u.p from unnest(p_party) as u(p)
    join public.members m on m.id = u.p and m.rank_id is not null
    where u.p is distinct from p_killer limit 40) s
$$;

-- Only on someone still kill on sight, and not within a minute of the last kill on them (that's the same kill:
-- join it instead), stamped now. Where it happened becomes where they were last seen.
create or replace function public.kos_kill_stamp() returns trigger language plpgsql set search_path = public as $$
begin
  new.killed_at := now();
  new.zone := btrim(regexp_replace(new.zone, '\s+', ' ', 'g'));
  new.note := btrim(new.note);
  new.party := public.kos_party_clean(new.party, new.killer_id);
  new.discord_message_id := null;
  if not exists (select 1 from public.kos k where k.id = new.kos_id and k.cleared_at is null) then
    raise exception 'kos_kill_not_wanted: they are no longer kill on sight';
  end if;
  if exists (select 1 from public.kos_kills x where x.kos_id = new.kos_id and x.killed_at > now() - interval '1 minute') then
    raise exception 'kos_kill_too_soon: a kill on them was logged a moment ago';
  end if;
  if new.zone <> '' then update public.kos set zone = new.zone where id = new.kos_id and zone is distinct from new.zone; end if;
  return new;
end $$;
drop trigger if exists kos_kill_stamp on public.kos_kills;
create trigger kos_kill_stamp before insert on public.kos_kills for each row execute function public.kos_kill_stamp();

-- In on someone else's kill: add yourself (and anyone else who was there), within half an hour of it.
create or replace function public.kos_join_kill(p_kill uuid, p_party uuid[] default '{}') returns void
language plpgsql security definer set search_path = public as $$
declare x public.kos_kills;
begin
  if not public.is_approved(auth.uid()) then raise exception 'kos_kill_members_only: members only'; end if;
  select * into x from public.kos_kills where id = p_kill for update;
  if not found then raise exception 'kos_kill_gone: that kill was taken back'; end if;
  if x.killed_at < now() - interval '30 minutes' then raise exception 'kos_kill_too_late: that kill is too long ago to join'; end if;
  update public.kos_kills set party = public.kos_party_clean(x.party || auth.uid() || coalesce(p_party, '{}'), x.killer_id)
    where id = p_kill;
end $$;

-- Not in on it after all: off the kill's party.
create or replace function public.kos_leave_kill(p_kill uuid) returns void
language sql security definer set search_path = public as $$
  update public.kos_kills set party = array_remove(party, auth.uid()) where id = p_kill and auth.uid() = any(party)
$$;

-- A kill logged: announce it (and count it on the post). Someone joined or left it: edit the announcement.
-- Taken back: count again, unless the mark went with it.
create or replace function public.discord_on_kos_kill() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'DELETE' then
    if exists (select 1 from public.kos where id = old.kos_id) then
      perform public.discord_call(jsonb_build_object('kind', 'kos', 'kos_id', old.kos_id));
    end if;
    return old;
  end if;
  perform public.discord_call(jsonb_build_object('kind', case when tg_op = 'UPDATE' then 'kos_kill_edit' else 'kos_kill' end,
                                                 'kill_id', new.id));
  return new;
end $$;
drop trigger if exists discord_kos_kill on public.kos_kills;
create trigger discord_kos_kill after insert or delete on public.kos_kills
  for each row execute function public.discord_on_kos_kill();
drop trigger if exists discord_kos_kill_party on public.kos_kills;
create trigger discord_kos_kill_party after update on public.kos_kills for each row
  when (old.party is distinct from new.party) execute function public.discord_on_kos_kill();

-- ----- What the functions call (service key only) -----

create or replace function public.discord_hook_ok(p_secret text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.discord_state where id = 1 and p_secret <> '' and hook_secret = p_secret)
$$;

-- One post or edit per event per refresh_gap_seconds. 'now': go (and 'post' if any caller may create the post);
-- 'wait': come back in wait_ms as the one waiter; 'skip': a waiter already has it, and will see this change too.
create or replace function public.discord_claim_sync(p_event uuid, p_post boolean, p_waiter boolean) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  s public.discord_sync;
  gap interval := make_interval(secs => coalesce((select refresh_gap_seconds from public.discord_state where id = 1), 5));
  ready timestamptz;
begin
  if not exists (select 1 from public.events where id = p_event) then return jsonb_build_object('action', 'skip'); end if;
  insert into public.discord_sync (event_id) values (p_event) on conflict do nothing;
  select * into s from public.discord_sync where event_id = p_event for update;
  ready := greatest(s.synced_at + gap, s.busy_until);
  if ready > now() then
    if not p_waiter and s.pending_since > now() - interval '1 minute' then
      update public.discord_sync set pending_post = pending_post or p_post where event_id = p_event;
      return jsonb_build_object('action', 'skip');
    end if;
    update public.discord_sync set pending_since = now(), pending_post = pending_post or p_post where event_id = p_event;
    return jsonb_build_object('action', 'wait', 'wait_ms', ceil(extract(epoch from ready - now()) * 1000)::int);
  end if;
  update public.discord_sync
    set synced_at = now(), busy_until = now() + interval '20 seconds', pending_since = null, pending_post = false
    where event_id = p_event;
  return jsonb_build_object('action', 'now', 'post', p_post or s.pending_post);
end $$;

create or replace function public.discord_sync_done(p_event uuid) returns void
language sql security definer set search_path = public as $$
  update public.discord_sync set busy_until = null where event_id = p_event
$$;

-- An event as its post shows it: who's going is listed by character (else the member's name).
create or replace function public.discord_event_view(p_event uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', e.id, 'title', e.title, 'starts_at', e.starts_at, 'duration_minutes', e.duration_minutes,
    'description', e.description, 'need_tank', e.need_tank, 'need_healer', e.need_healer, 'need_dps', e.need_dps,
    'discord_message_id', e.discord_message_id,
    'guild_name', (select g.name from public.guild g where g.id = 1),
    'signups', coalesce((select jsonb_agg(jsonb_build_object('role', s.role, 'status', s.status,
                                                             'name', coalesce(c.name, m.display_name))
                                          order by c.is_main desc nulls last, coalesce(c.name, m.display_name))
                         from public.signups s
                         left join public.characters c on c.id = s.character_id
                         left join public.members m on m.id = s.member_id
                         where s.event_id = e.id), '[]'::jsonb))
  from public.events e where e.id = p_event
$$;

create or replace function public.discord_set_message(p_event uuid, p_message text) returns void
language sql security definer set search_path = public as $$
  update public.events set discord_message_id = p_message where id = p_event
$$;

-- A member as the posts name them: their main character, else their name.
create or replace function public.discord_who(p_member uuid) returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select c.name from public.characters c where c.member_id = p_member and c.is_main limit 1),
                  (select m.display_name from public.members m where m.id = p_member))
$$;

-- A member's Discord user id (they signed in with Discord), to ping them.
create or replace function public.discord_user_of(p_member uuid) returns text
language sql stable security definer set search_path = public as $$
  select coalesce(i.provider_id, i.identity_data ->> 'sub') from auth.identities i
  where i.user_id = p_member and i.provider = 'discord' limit 1
$$;

-- A mark as its post shows it, with its contract's bounty and kills.
create or replace function public.discord_kos_view(p_kos uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', k.id, 'name', k.name, 'level', k.level, 'race', k.race, 'class_id', k.class_id, 'guild', k.guild,
    'zone', k.zone, 'reason', k.reason, 'danger', k.danger, 'created_at', k.created_at, 'updated_at', k.updated_at,
    'cleared_at', k.cleared_at, 'discord_message_id', k.discord_message_id,
    'marked_by', coalesce(public.discord_who(k.created_by), ''),
    'cleared_by', public.discord_who(k.cleared_by),
    'bounty', k.bounty,
    'kills', (select count(*) from public.kos_kills x where x.kos_id = k.id),
    'last_kill_at', (select max(x.killed_at) from public.kos_kills x where x.kos_id = k.id),
    'last_killer', (select public.discord_who(x.killer_id) || case when cardinality(x.party) > 0 then ' +' || cardinality(x.party) else '' end
                    from public.kos_kills x where x.kos_id = k.id order by x.killed_at desc limit 1),
    'guild_name', (select g.name from public.guild g where g.id = 1))
  from public.kos k where k.id = p_kos
$$;

-- A kill as its announcement tells it: who, where, which kill of the contract, and who filed it (to ping them).
create or replace function public.discord_kos_kill_view(p_kill uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', x.id, 'kos_id', k.id, 'name', k.name, 'level', k.level, 'race', k.race, 'class_id', k.class_id, 'danger', k.danger,
    'killed_at', x.killed_at, 'zone', x.zone, 'note', x.note,
    'killer', coalesce(public.discord_who(x.killer_id), 'Someone'),
    'party', (select coalesce(jsonb_agg(n order by n), '[]'::jsonb) from (select public.discord_who(u.p) as n from unnest(x.party) as u(p)) s
              where n is not null),
    'filer', coalesce(public.discord_who(k.created_by), ''),
    'filer_discord_id', public.discord_user_of(k.created_by),
    'own', k.created_by is not null and (k.created_by = x.killer_id or k.created_by = any(x.party)),
    'discord_message_id', x.discord_message_id,
    'kill_number', (select count(*) from public.kos_kills y where y.kos_id = k.id
                    and (y.killed_at < x.killed_at or (y.killed_at = x.killed_at and y.id <= x.id))),
    'bounty', k.bounty, 'kos_message_id', k.discord_message_id,
    'guild_name', (select g.name from public.guild g where g.id = 1))
  from public.kos_kills x join public.kos k on k.id = x.kos_id where x.id = p_kill
$$;

-- The kill's announcement, once posted.
create or replace function public.discord_set_kill_message(p_kill uuid, p_message text) returns void
language sql security definer set search_path = public as $$
  update public.kos_kills set discord_message_id = p_message where id = p_kill
$$;

-- The "I killed them" button on a mark's post, pressed by a Discord user: log the kill as them, as the site would.
-- Pressed within a few minutes of someone else's kill on them, it's the same fight: they join that kill.
create or replace function public.discord_kos_kill(p_discord_id text, p_kos uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  k public.kos;
  uid uuid;
  approved boolean;
  recent public.kos_kills;
begin
  select * into k from public.kos where id = p_kos;
  if not found then return jsonb_build_object('result', 'no_kos'); end if;
  if k.cleared_at is not null then return jsonb_build_object('result', 'cleared', 'name', k.name); end if;
  select i.user_id into uid from auth.identities i
    where i.provider = 'discord' and (i.provider_id = p_discord_id or i.identity_data ->> 'sub' = p_discord_id)
    limit 1;
  select m.rank_id is not null into approved from public.members m where m.id = uid;
  if approved is null then return jsonb_build_object('result', 'not_member', 'name', k.name); end if;
  if not approved then return jsonb_build_object('result', 'waiting', 'name', k.name); end if;
  select * into recent from public.kos_kills x where x.kos_id = p_kos and x.killed_at > now() - interval '3 minutes'
    order by x.killed_at desc limit 1 for update;
  if found then
    if uid = recent.killer_id or uid = any(recent.party) then return jsonb_build_object('result', 'already', 'name', k.name); end if;
    update public.kos_kills set party = public.kos_party_clean(recent.party || uid, recent.killer_id) where id = recent.id;
    return jsonb_build_object('result', 'joined', 'name', k.name, 'killer', coalesce(public.discord_who(recent.killer_id), 'someone'),
                              'kills', (select count(*) from public.kos_kills where kos_id = p_kos));
  end if;
  insert into public.kos_kills (kos_id, killer_id) values (p_kos, uid);
  return jsonb_build_object('result', 'killed', 'name', k.name,
                            'kills', (select count(*) from public.kos_kills where kos_id = p_kos));
end $$;

-- True for the one caller that may post the mark (no post yet, and none on its way in the last 30 seconds).
create or replace function public.discord_claim_kos_post(p_kos uuid) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  update public.kos set discord_posting_at = now()
    where id = p_kos and discord_message_id is null
      and (discord_posting_at is null or discord_posting_at < now() - interval '30 seconds');
  return found;
end $$;

create or replace function public.discord_set_kos_message(p_kos uuid, p_message text) returns void
language sql security definer set search_path = public as $$
  update public.kos set discord_message_id = p_message, discord_posting_at = null where id = p_kos
$$;

-- A button pressed by a Discord user: sign them up with that role (or mark them out), as the site would.
-- Their character: one that plays the role (their main first), else the one already signed up, else their main.
create or replace function public.discord_button(p_discord_id text, p_event uuid, p_choice text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  e public.events;
  uid uuid;
  approved boolean;
  cur public.signups;
  ch public.characters;
  picked text;
begin
  if p_choice not in ('tank', 'healer', 'dps', 'out') then raise exception 'Unknown choice %', p_choice; end if;
  select * into e from public.events where id = p_event;
  if not found then return jsonb_build_object('result', 'no_event'); end if;
  if e.starts_at + make_interval(mins => e.duration_minutes) < now() then
    return jsonb_build_object('result', 'over', 'title', e.title);
  end if;
  select i.user_id into uid from auth.identities i
    where i.provider = 'discord' and (i.provider_id = p_discord_id or i.identity_data ->> 'sub' = p_discord_id)
    limit 1;
  select m.rank_id is not null into approved from public.members m where m.id = uid;
  if approved is null then return jsonb_build_object('result', 'not_member', 'title', e.title); end if;
  if not approved then return jsonb_build_object('result', 'waiting', 'title', e.title); end if;

  select * into cur from public.signups s where s.event_id = p_event and s.member_id = uid;
  if p_choice = 'out' and cur.character_id is not null then
    update public.signups set status = 'out' where event_id = p_event and member_id = uid;
    return jsonb_build_object('result', 'out', 'title', e.title);
  end if;
  select * into ch from public.characters c where c.member_id = uid
    order by (c.role = p_choice) desc, (c.id is not distinct from cur.character_id) desc, c.is_main desc, c.level desc nulls last, c.name
    limit 1;
  if not found then return jsonb_build_object('result', 'no_character', 'title', e.title); end if;
  picked := case when p_choice = 'out' then ch.role else p_choice end;
  insert into public.signups (event_id, member_id, character_id, role, status)
    values (p_event, uid, ch.id, picked, case when p_choice = 'out' then 'out' else 'in' end)
    on conflict (event_id, member_id) do update
      set character_id = excluded.character_id, role = excluded.role, status = excluded.status;
  if p_choice = 'out' then return jsonb_build_object('result', 'out', 'title', e.title); end if;
  return jsonb_build_object('result', 'in', 'title', e.title, 'role', picked, 'character', ch.name);
end $$;

-- Events whose reminder is due: posted, not yet reminded, starting within reminder_minutes.
create or replace function public.discord_reminder_due(ev public.events) returns boolean
language sql stable set search_path = public as $$
  select ev.discord_message_id is not null and ev.discord_reminded_at is null and ev.starts_at > now()
     and ev.starts_at <= now() + make_interval(mins => coalesce((select reminder_minutes from public.discord_state where id = 1), 60))
$$;

-- Claims the due reminders (so each goes out once) and hands back who's going, with their Discord ids.
create or replace function public.discord_claim_reminders() returns jsonb
language plpgsql security definer set search_path = public as $$
declare result jsonb;
begin
  with due as (
    update public.events ev set discord_reminded_at = now()
    where public.discord_reminder_due(ev)
    returning ev.id, ev.title, ev.starts_at, ev.discord_message_id
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', d.id, 'title', d.title, 'starts_at', d.starts_at, 'message_id', d.discord_message_id,
    'people', coalesce((
      select jsonb_agg(jsonb_build_object(
        'role', s.role, 'name', m.display_name,
        'discord_id', (select coalesce(i.provider_id, i.identity_data ->> 'sub') from auth.identities i
                       where i.user_id = s.member_id and i.provider = 'discord' limit 1)
      ) order by m.display_name)
      from public.signups s join public.members m on m.id = s.member_id
      where s.event_id = d.id and s.status = 'in'), '[]'::jsonb)
  )), '[]'::jsonb) into result
  from due d;
  return result;
end $$;

create or replace function public.discord_unclaim_reminder(p_event uuid) returns void
language sql security definer set search_path = public as $$
  update public.events set discord_reminded_at = null where id = p_event
$$;

-- The cron job: wakes the function only when a reminder is due.
create or replace function public.discord_reminder_tick() returns void
language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from public.events ev where public.discord_reminder_due(ev)) then
    perform public.discord_call('{"kind": "reminders"}'::jsonb);
  end if;
end $$;

revoke execute on function public.discord_call(jsonb), public.discord_hook_ok(text), public.discord_claim_sync(uuid, boolean, boolean),
  public.discord_sync_done(uuid), public.discord_event_view(uuid), public.discord_set_message(uuid, text),
  public.discord_button(text, uuid, text), public.discord_reminder_due(public.events), public.discord_claim_reminders(),
  public.discord_unclaim_reminder(uuid), public.discord_reminder_tick(), public.discord_on_kos(), public.discord_kos_view(uuid),
  public.discord_claim_kos_post(uuid), public.discord_set_kos_message(uuid, text), public.discord_on_kos_kill(),
  public.discord_who(uuid), public.discord_user_of(uuid), public.discord_kos_kill_view(uuid), public.discord_kos_kill(text, uuid),
  public.discord_set_kill_message(uuid, text) from public, anon, authenticated;
revoke execute on function public.kos_join_kill(uuid, uuid[]), public.kos_leave_kill(uuid) from public, anon;
grant execute on function public.kos_join_kill(uuid, uuid[]), public.kos_leave_kill(uuid) to authenticated;
grant execute on function public.discord_hook_ok(text), public.discord_claim_sync(uuid, boolean, boolean),
  public.discord_sync_done(uuid), public.discord_event_view(uuid), public.discord_set_message(uuid, text),
  public.discord_button(text, uuid, text), public.discord_claim_reminders(), public.discord_unclaim_reminder(uuid),
  public.discord_kos_view(uuid), public.discord_claim_kos_post(uuid), public.discord_set_kos_message(uuid, text),
  public.discord_kos_kill_view(uuid), public.discord_kos_kill(text, uuid), public.discord_set_kill_message(uuid, text) to service_role;

-- Every 5 minutes (Supabase: Integrations > Cron shows it as discord-reminders).
select cron.schedule('discord-reminders', '*/5 * * * *', 'select public.discord_reminder_tick()');

-- ---------- End of Discord bot ----------
-- Then point it at your project to switch it on (discord-bot.sql does this for Fantasy Force):
--   update public.discord_state set functions_url = 'https://YOUR-PROJECT.supabase.co/functions/v1' where id = 1;

-- ---------- Battle.net sync ----------
-- Every hour the blizzard-sync Edge Function reads the guild from Blizzard's API (WoW Forever's Armory data):
-- the in-game guild list becomes Blizzard's roster (race, portrait, last login and professions too), and the
-- site's characters get their level, race and professions, matched by full name. It needs the Supabase secrets
-- BLIZZARD_CLIENT_ID and BLIZZARD_CLIENT_SECRET, and the Discord bot's settings in discord_state (where the
-- functions are, and the secret the database sends them). Until functions_url is set nothing calls out.

alter table public.ingame_roster add column if not exists sync_requested_at timestamptz; -- a sync is on its way
alter table public.ingame_roster add column if not exists sync_error text; -- why the last sync failed; null once one works

-- "Link Battle.net": Blizzard's login proves which characters are a member's. Only the functions set bnet_id.
alter table public.characters add column if not exists bnet_id bigint; -- Blizzard's character id, once its owner linked Battle.net
create unique index if not exists characters_bnet on public.characters (bnet_id);
-- The in-game rank (0 = Guild Master) a site rank stands for: members who linked Battle.net get the site rank of
-- their best in-game rank, every hourly sync. Officers set it on the Officers page; at first only Guild Master.
alter table public.ranks add column if not exists game_rank int check (game_rank between 0 and 9);
update public.ranks set game_rank = 0
where id = (select id from public.ranks order by sort limit 1) and not exists (select 1 from public.ranks where game_rank is not null);

-- One row per login on its way to Blizzard and back (at most 15 minutes). No row rules: the functions only.
create table if not exists public.bnet_link_states (
  state text primary key,
  member_id uuid not null references public.members on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.bnet_link_states enable row level security;
revoke all on public.bnet_link_states from anon, authenticated;

create or replace function public.guard_character_bnet() returns trigger
language plpgsql set search_path = public as $$
begin
  if auth.uid() is null then return new; end if; -- the functions and the SQL Editor
  if tg_op = 'INSERT' then new.bnet_id := null; else new.bnet_id := old.bnet_id; end if;
  return new;
end $$;
drop trigger if exists guard_character_bnet on public.characters;
create trigger guard_character_bnet before insert or update on public.characters for each row execute function public.guard_character_bnet();

-- Calls blizzard-sync (pg_net sends once the transaction commits).
create or replace function public.blizzard_call() returns void
language plpgsql security definer set search_path = public as $$
declare s public.discord_state;
begin
  select * into s from public.discord_state where id = 1;
  if coalesce(s.functions_url, '') = '' then return; end if;
  perform net.http_post(
    url := rtrim(s.functions_url, '/') || '/blizzard-sync',
    body := '{}'::jsonb,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-hook-secret', s.hook_secret),
    timeout_milliseconds := 10000);
exception when others then
  raise warning 'Battle.net sync call failed: %', sqlerrm;
end $$;

-- "Sync from Battle.net" on the Officers page: an officer, at most once a minute.
create or replace function public.blizzard_sync_now() returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_officer() then raise exception 'Only officers can sync the guild'; end if;
  if coalesce((select functions_url from public.discord_state where id = 1), '') = '' then
    raise exception 'The Battle.net sync isn''t switched on: set discord_state.functions_url (supabase/DISCORD-SETUP.md)';
  end if;
  if exists (select 1 from public.ingame_roster where id = 1 and sync_requested_at > now() - interval '1 minute') then
    raise exception 'Already syncing: give it a minute';
  end if;
  insert into public.ingame_roster (id, members, sync_requested_at) values (1, '[]', now())
  on conflict (id) do update set sync_requested_at = now();
  perform public.blizzard_call();
end $$;

-- ----- What blizzard-sync calls (service key only) -----

-- The guild to look up, and what the site has now.
create or replace function public.blizzard_state() returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'guild', (select jsonb_build_object('name', name, 'region', region) from public.guild where id = 1),
    'ingame', (select members from public.ingame_roster where id = 1),
    'characters', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'name', name, 'level', level, 'race', race, 'professions', professions, 'bnet_id', bnet_id))
      from public.characters), '[]'::jsonb))
$$;

-- Blizzard's roster becomes the in-game guild list; the site's characters it knows get their level, race and professions.
create or replace function public.blizzard_save(p_members jsonb, p_characters jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into public.ingame_roster (id, updated_at, recorded_by, members, sync_requested_at, sync_error)
  values (1, now(), 'Battle.net', p_members, null, null)
  on conflict (id) do update set updated_at = now(), recorded_by = 'Battle.net', members = p_members, sync_requested_at = null, sync_error = null;
  update public.characters c set
    level = coalesce((x->>'level')::int, c.level),
    race = coalesce(x->>'race', c.race),
    professions = coalesce(x->'professions', c.professions)
  from jsonb_array_elements(coalesce(p_characters, '[]'::jsonb)) x
  where c.id = (x->>'id')::uuid;
  perform public.bnet_apply_ranks();
end $$;

create or replace function public.blizzard_failed(p_message text) returns void
language sql security definer set search_path = public as $$
  insert into public.ingame_roster (id, members, sync_error) values (1, '[]', p_message)
  on conflict (id) do update set sync_error = p_message, sync_requested_at = null
$$;

-- Members who linked Battle.net take the site rank standing for their best in-game rank (ranks.game_rank). One with
-- no such site rank keeps theirs, or, waiting for approval, is let in at the lowest non-officer rank: Blizzard says
-- they're in the guild.
create or replace function public.bnet_apply_ranks() returns void
language plpgsql security definer set search_path = public as $$
declare r record; v_target int;
begin
  for r in
    select c.member_id, min((g->>'rank_index')::int) as best
    from public.characters c
    join public.ingame_roster ir on ir.id = 1
    cross join lateral jsonb_array_elements(ir.members) g
    where c.bnet_id is not null and (g->>'id') is not null and (g->>'id')::bigint = c.bnet_id
    group by c.member_id
  loop
    v_target := (select id from public.ranks where game_rank = r.best order by sort limit 1);
    if v_target is null and (select rank_id from public.members where id = r.member_id) is null then
      v_target := (select id from public.ranks where not is_officer order by sort desc limit 1);
    end if;
    if v_target is not null then
      update public.members set rank_id = v_target where id = r.member_id and rank_id is distinct from v_target;
    end if;
  end loop;
end $$;

-- "Link Battle.net" on My characters: a one-time state for the signed-in member's trip to Blizzard's login.
create or replace function public.bnet_link_start() returns text
language plpgsql security definer set search_path = public as $$
declare v text := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
begin
  if auth.uid() is null or not exists (select 1 from public.members where id = auth.uid()) then
    raise exception 'Sign in with Discord first';
  end if;
  delete from public.bnet_link_states where member_id = auth.uid() or created_at < now() - interval '15 minutes';
  insert into public.bnet_link_states (state, member_id) values (v, auth.uid());
  return v;
end $$;

-- Back from Blizzard: the member's characters in the guild (p_characters: [{bnet_id, name, level, class_id, race}])
-- are theirs. One already on the site (by Blizzard id, else by name) moves to them; the rest are added.
create or replace function public.bnet_link_finish(p_state text, p_characters jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_member uuid; c jsonb; v_id uuid;
begin
  delete from public.bnet_link_states where created_at < now() - interval '15 minutes';
  delete from public.bnet_link_states where state = p_state returning member_id into v_member;
  if v_member is null then return jsonb_build_object('ok', false, 'error', 'expired'); end if;
  for c in select * from jsonb_array_elements(coalesce(p_characters, '[]'::jsonb)) loop
    v_id := (select id from public.characters where bnet_id = (c->>'bnet_id')::bigint);
    if v_id is null then
      v_id := (select id from public.characters where lower(name) = lower(c->>'name') and bnet_id is null
               order by (member_id = v_member) desc limit 1);
    end if;
    if v_id is not null then
      update public.characters set
        bnet_id = (c->>'bnet_id')::bigint,
        name = c->>'name',
        level = coalesce((c->>'level')::int, level),
        race = coalesce(nullif(c->>'race', ''), race),
        is_main = (member_id = v_member and is_main),
        member_id = v_member
      where id = v_id;
    else
      insert into public.characters (member_id, name, race, class_id, spec, role, level, bnet_id)
      values (v_member, c->>'name', coalesce(c->>'race', ''), coalesce(nullif(c->>'class_id', ''), 'warrior'), '', 'dps',
              (c->>'level')::int, (c->>'bnet_id')::bigint);
    end if;
  end loop;
  if not exists (select 1 from public.characters where member_id = v_member and is_main) then
    update public.characters set is_main = true
    where id = (select id from public.characters where member_id = v_member order by level desc nulls last limit 1);
  end if;
  perform public.bnet_apply_ranks();
  return jsonb_build_object('ok', true);
end $$;

revoke execute on function public.blizzard_call(), public.blizzard_sync_now(), public.blizzard_state(),
  public.blizzard_save(jsonb, jsonb), public.blizzard_failed(text), public.bnet_apply_ranks(), public.bnet_link_start(),
  public.bnet_link_finish(text, jsonb) from public, anon, authenticated;
grant execute on function public.blizzard_sync_now(), public.bnet_link_start() to authenticated;
grant execute on function public.blizzard_state(), public.blizzard_save(jsonb, jsonb), public.blizzard_failed(text),
  public.bnet_link_finish(text, jsonb) to service_role;

-- Every hour at 7 past (Supabase: Integrations > Cron shows it as blizzard-sync). Running this again just updates it.
select cron.schedule('blizzard-sync', '7 * * * *', 'select public.blizzard_call()');

-- ---------- End of Battle.net sync ----------

-- ---------- Bug reports ----------
-- RP Voices bug reports synced from FantasyForce.lua (FantasyForceDB.rpBugReports) or pasted on the site.
-- Keyed by the addon's report id so repeated uploads upsert idempotently with zero duplicates.
-- Approved members can submit and read reports; officers update status (open / fixed / dismissed) or delete them.

create table if not exists public.bug_reports (
  id text primary key,
  reported_at text,
  reporter text not null,
  addon_version text,
  character_name text,
  character_class text,
  character_race text,
  voice text,
  zone text,
  note text not null default '',
  payload text not null default '',
  source text not null default 'addon_file' check (source in ('addon_file', 'web')),
  status text not null default 'open' check (status in ('open', 'fixed', 'dismissed')),
  submitted_by uuid default auth.uid() references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists bug_reports_created_at on public.bug_reports (created_at desc);
create index if not exists bug_reports_status on public.bug_reports (status);

create or replace function public.touch_bug_report() returns trigger
language plpgsql set search_path = public as $$
begin
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists touch_bug_report on public.bug_reports;
create trigger touch_bug_report before update on public.bug_reports
  for each row execute function public.touch_bug_report();

alter table public.bug_reports enable row level security;
grant select, insert, update, delete on public.bug_reports to authenticated;

drop policy if exists "members read bug reports" on public.bug_reports;
create policy "members read bug reports" on public.bug_reports for select
  using (public.is_approved(auth.uid()));

drop policy if exists "members submit bug reports" on public.bug_reports;
create policy "members submit bug reports" on public.bug_reports for insert
  with check (
    public.is_approved(auth.uid())
    and (submitted_by is null or submitted_by = auth.uid())
    and (status = 'open' or public.is_officer())
  );

drop policy if exists "officers update bug reports" on public.bug_reports;
create policy "officers update bug reports" on public.bug_reports for update
  using (public.is_officer())
  with check (public.is_officer());

drop policy if exists "officers delete bug reports" on public.bug_reports;
create policy "officers delete bug reports" on public.bug_reports for delete
  using (public.is_officer());

-- ---------- End of Bug reports ----------

-- ---------- After your first sign-in ----------
-- Make yourself Guild Master (put your Discord display name in), then everything else is done on the site:
--
--   update public.members set rank_id = (select id from public.ranks order by sort limit 1)
--   where display_name = 'YourDiscordName';
