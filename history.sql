-- Room Checkout - version history.
-- Paste this whole file into the Supabase SQL Editor and run it once (after
-- schema.sql). Running it again is safe: every statement replaces itself.
--
-- What it does
--   Every insert, edit and delete on rooms, exceptions and reservations is
--   written to public.change_log by a database trigger, with the record as it
--   was before and after. Because the trigger lives in Postgres, nothing is
--   missed: saves from any browser, restore.py, or the SQL editor all land here.
--
--   The page tags each save with a group id and a short label ("Save change ·
--   AMP Lessons, December 7, 2026") so a save that touches nine dates shows up
--   as one version, not nine. Writes that arrive without a tag are grouped by
--   database transaction instead.
--
--   restore_to(n) puts every record back the way it was right after change n.
--   The restore is itself logged as a new version, so a restore can be undone
--   by restoring to the version just before it.

create table if not exists public.change_log (
  id          bigint generated always as identity primary key,
  changed_at  timestamptz not null default now(),
  group_id    text not null,             -- one per save in the page
  label       text,                      -- what was clicked, as the page named it
  changed_by  text,                      -- signed-in email, or the database role
  tbl         text not null,             -- rooms | exceptions | reservations
  row_id      text not null,
  op          text not null check (op in ('insert','update','delete')),
  old_data    jsonb,                     -- null for an insert
  new_data    jsonb                      -- null for a delete
);
create index if not exists change_log_group_idx on public.change_log (group_id);
create index if not exists change_log_row_idx   on public.change_log (tbl, row_id, id);
create index if not exists change_log_time_idx  on public.change_log (changed_at desc);

alter table public.change_log enable row level security;

-- Only signed-in editors can read the history. Nobody can write to it directly:
-- there is no insert/update/delete policy or grant, so the trigger below is the
-- only way in, and the log cannot be edited to hide a change.
drop policy if exists read_change_log on public.change_log;
create policy read_change_log on public.change_log for select to authenticated using (true);
revoke all on public.change_log from anon, authenticated;
grant select on public.change_log to authenticated;

create or replace function public.log_change() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  h   json;
  gid text;
  lbl text;
  who text;
begin
  -- an upsert that leaves the record exactly as it was is not a change
  if tg_op = 'UPDATE' and old.data is not distinct from new.data then
    return null;
  end if;

  -- PostgREST passes the request headers in as JSON; absent in the SQL editor
  begin
    h := nullif(current_setting('request.headers', true), '')::json;
  exception when others then
    h := null;
  end;
  gid := coalesce(nullif(h->>'x-change-group', ''), 'tx' || txid_current()::text);
  lbl := left(nullif(h->>'x-change-label', ''), 300);

  begin
    who := nullif(current_setting('request.jwt.claims', true), '')::json->>'email';
  exception when others then
    who := null;
  end;
  who := coalesce(who, session_user);

  insert into public.change_log (group_id, label, changed_by, tbl, row_id, op, old_data, new_data)
  values (
    gid, lbl, who, tg_table_name,
    case when tg_op = 'DELETE' then old.id::text else new.id::text end,
    lower(tg_op),
    case when tg_op <> 'INSERT' then old.data end,
    case when tg_op <> 'DELETE' then new.data end
  );
  return null;
end $$;

drop trigger if exists log_rooms        on public.rooms;
drop trigger if exists log_exceptions   on public.exceptions;
drop trigger if exists log_reservations on public.reservations;
create trigger log_rooms        after insert or update or delete on public.rooms
  for each row execute function public.log_change();
create trigger log_exceptions   after insert or update or delete on public.exceptions
  for each row execute function public.log_change();
create trigger log_reservations after insert or update or delete on public.reservations
  for each row execute function public.log_change();

-- Put everything back the way it was right after change number `target`.
-- For each record changed since then, the first later change holds the record
-- as it stood at `target` (its old_data); null means it did not exist yet, so
-- it is deleted. Runs as the caller, so the usual row-level security applies:
-- only a signed-in editor can restore. Returns how many records it changed.
create or replace function public.restore_to(target bigint) returns integer
language plpgsql security invoker set search_path = public as $$
declare
  r record;
  n integer := 0;
  c integer;
begin
  -- the baseline is the oldest state the log knows in full; going further back
  -- would read "did not exist" for every record and empty the tables
  if target < (select coalesce(max(id), 0) from public.change_log where group_id = 'baseline') then
    raise exception 'That is older than the start of the version history.';
  end if;

  for r in
    select distinct on (tbl, row_id) tbl, row_id, old_data
    from public.change_log
    where id > target
    order by tbl, row_id, id
  loop
    if r.tbl = 'reservations' then
      if r.old_data is null then
        delete from public.reservations where id = r.row_id::uuid;
      else
        insert into public.reservations (id, data, updated_at) values (r.row_id::uuid, r.old_data, now())
        on conflict (id) do update set data = excluded.data, updated_at = now()
          where reservations.data is distinct from excluded.data;
      end if;
    elsif r.tbl = 'exceptions' then
      if r.old_data is null then
        delete from public.exceptions where id = r.row_id;
      else
        insert into public.exceptions (id, data, updated_at) values (r.row_id, r.old_data, now())
        on conflict (id) do update set data = excluded.data, updated_at = now()
          where exceptions.data is distinct from excluded.data;
      end if;
    elsif r.tbl = 'rooms' then
      if r.old_data is null then
        delete from public.rooms where id = r.row_id;
      else
        insert into public.rooms (id, data, updated_at) values (r.row_id, r.old_data, now())
        on conflict (id) do update set data = excluded.data, updated_at = now()
          where rooms.data is distinct from excluded.data;
      end if;
    end if;
    get diagnostics c = row_count;   -- 0 when the record was already that way
    n := n + c;
  end loop;
  return n;
end $$;

revoke all on function public.restore_to(bigint) from public, anon;
grant execute on function public.restore_to(bigint) to authenticated;

-- A starting point, so the very first edit after this file runs can be rolled
-- back too: one "baseline" entry per existing record, recording it as it is now.
-- Only added once.
insert into public.change_log (group_id, label, changed_by, tbl, row_id, op, old_data, new_data)
select 'baseline', 'Version history turned on', session_user, t.tbl, t.id, 'insert', null, t.data
from (
  select 'rooms' as tbl, id::text as id, data from public.rooms
  union all select 'exceptions', id::text, data from public.exceptions
  union all select 'reservations', id::text, data from public.reservations
) t
where not exists (select 1 from public.change_log where group_id = 'baseline');
