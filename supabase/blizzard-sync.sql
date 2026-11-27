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
