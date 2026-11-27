-- Fantasy Force: the hourly Battle.net sync's part of the database. Paste all of this into Supabase's SQL Editor
-- once, after discord-bot.sql (SQL Editor > New query > paste > Run). Safe to run again. schema.sql holds the same
-- section, for new projects.

-- ---------- Battle.net sync ----------
-- Every hour the blizzard-sync Edge Function reads the guild from Blizzard's API (WoW Forever's Armory data):
-- the in-game guild list becomes Blizzard's roster (race, portrait, last login and professions too), and the
-- site's characters get their level, race and professions, matched by full name. It needs the Supabase secrets
-- BLIZZARD_CLIENT_ID and BLIZZARD_CLIENT_SECRET, and the Discord bot's settings in discord_state (where the
-- functions are, and the secret the database sends them). Until functions_url is set nothing calls out.

alter table public.ingame_roster add column if not exists sync_requested_at timestamptz; -- a sync is on its way
alter table public.ingame_roster add column if not exists sync_error text; -- why the last sync failed; null once one works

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
    'characters', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'name', name, 'level', level, 'race', race, 'professions', professions))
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
end $$;

create or replace function public.blizzard_failed(p_message text) returns void
language sql security definer set search_path = public as $$
  insert into public.ingame_roster (id, members, sync_error) values (1, '[]', p_message)
  on conflict (id) do update set sync_error = p_message, sync_requested_at = null
$$;

revoke execute on function public.blizzard_call(), public.blizzard_sync_now(), public.blizzard_state(),
  public.blizzard_save(jsonb, jsonb), public.blizzard_failed(text) from public, anon, authenticated;
grant execute on function public.blizzard_sync_now() to authenticated;
grant execute on function public.blizzard_state(), public.blizzard_save(jsonb, jsonb), public.blizzard_failed(text) to service_role;

-- Every hour at 7 past (Supabase: Integrations > Cron shows it as blizzard-sync). Running this again just updates it.
select cron.schedule('blizzard-sync', '7 * * * *', 'select public.blizzard_call()');

-- ---------- End of Battle.net sync ----------
