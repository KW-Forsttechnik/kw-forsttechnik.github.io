-- Einmalig im vorgesehenen Supabase-Projekt ausführen.
-- Das Schema kw_statistik bleibt außerhalb der öffentlich exponierten API-Schemas.
begin;

create schema kw_statistik;
revoke all on schema kw_statistik from public, anon, authenticated;

create table kw_statistik.tageswerte (
  tag date primary key,
  aufrufe bigint not null check (aufrufe > 0)
);
alter table kw_statistik.tageswerte enable row level security;
revoke all on kw_statistik.tageswerte from public, anon, authenticated;

-- Keine Parameter, keine Besucherdaten und kein Rückgabewert mit Zählerstand.
create function kw_statistik.erhoehen() returns void
language sql volatile security definer set search_path = ''
as $$
  insert into kw_statistik.tageswerte as t (tag, aufrufe)
  select (now() at time zone 'Europe/Berlin')::date, 1
  where auth.uid() is null
    and current_setting('request.headers', true)::jsonb ->> 'origin' = 'https://kw-forsttechnik.github.io'
  on conflict (tag) do update set aufrufe = t.aufrufe + 1;
$$;
revoke all on function kw_statistik.erhoehen() from public, anon, authenticated;
grant usage on schema kw_statistik to anon;
grant execute on function kw_statistik.erhoehen() to anon;

create function public.kw_aufruf() returns void
language sql volatile security invoker set search_path = ''
as $$ select kw_statistik.erhoehen(); $$;
revoke all on function public.kw_aufruf() from public, anon, authenticated;
grant execute on function public.kw_aufruf() to anon;

-- Ansicht im Supabase-Dashboard für Projektadministratoren.
create view kw_statistik.uebersicht with (security_invoker = true) as
with datum as (select (now() at time zone 'Europe/Berlin')::date as heute)
select
  coalesce(sum(aufrufe) filter (where tag = heute), 0) as heute,
  coalesce(sum(aufrufe) filter (where tag = heute - 1), 0) as gestern,
  coalesce(sum(aufrufe) filter (where tag between heute - 6 and heute), 0) as letzte_7_tage,
  coalesce(sum(aufrufe) filter (where tag >= date_trunc('month', heute::timestamp)::date), 0) as dieser_monat,
  coalesce(sum(aufrufe), 0) as insgesamt
from kw_statistik.tageswerte cross join datum;
revoke all on kw_statistik.uebersicht from public, anon, authenticated;

commit;
