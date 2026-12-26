-- Fantasy Force: RP Voices bug reports table and row rules. Paste all of this into Supabase's SQL Editor once
-- (SQL Editor > New query > paste > Run). Safe to run again. schema.sql holds the same section, for new projects.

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
