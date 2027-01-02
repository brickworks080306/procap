-- Searching for a place, and naming the area under the pin, when adding a location to a post. The names come from
-- OpenStreetMap and are kept here (supabase/places/import_places.py fills the table), so nobody's search or pin
-- leaves ProCap (docs/adr/0027-place-names.md).

create table private.places (
  id text primary key, -- OpenStreetMap's own id, or 'procap/…' for an area it has no point for
  name text not null check (char_length(name) <= 80), -- fits posts.locality
  name_hi text,
  near text, -- the city or town it belongs to, to tell places with the same name apart
  lat double precision not null,
  lng double precision not null,
  is_area boolean not null, -- a colony, village or town that can name a pin; false for a landmark such as a mall
  size smallint not null, -- a bigger place is found from further away: a city 100, a town 20, a suburb 4, the rest 1
  -- What is matched: lower case without spaces or punctuation, so "c scheme" finds "C-Scheme".
  search_key text not null generated always as (regexp_replace(lower(name), '[[:space:][:punct:]]', '', 'g')) stored,
  search_key_hi text generated always as (regexp_replace(name_hi, '[[:space:][:punct:]]', '', 'g')) stored
);
-- Read only through the two functions below.
alter table private.places enable row level security;
create index places_search_idx on private.places using gin (search_key extensions.gin_trgm_ops, search_key_hi extensions.gin_trgm_ops);
create index places_area_idx on private.places (lat, lng) where is_area;

-- Kilometres between two points, close enough within one state.
create function private.km_between(lat1 double precision, lng1 double precision, lat2 double precision, lng2 double precision)
returns double precision
language sql
immutable
set search_path = ''
as $$
  select 111.2 * sqrt((lat1 - lat2) ^ 2 + ((lng1 - lng2) * cos(radians(lat1))) ^ 2);
$$;
revoke execute on function private.km_between (double precision, double precision, double precision, double precision) from public;

-- The eight best places for what was typed, in English or Hindi letters: the exact name first, then names that start
-- with it, then names that contain it, each nearest to the map first. A misspelt name finds the closest spellings.
create function public.search_places(query text, from_lat double precision, from_lng double precision)
returns table (name text, near text, lat double precision, lng double precision)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  needle text := regexp_replace(lower(query), '[[:space:][:punct:]]', '', 'g');
begin
  if needle is null or char_length(needle) not between 2 and 60 or from_lat is null or from_lng is null then
    return;
  end if;
  return query
    select p.name, p.near, p.lat, p.lng
    from private.places p
    where p.search_key like '%' || needle || '%' or p.search_key_hi like '%' || needle || '%'
    order by
      case
        when needle in (p.search_key, p.search_key_hi) then 0
        when p.search_key like needle || '%' or p.search_key_hi like needle || '%' then 1
        else 2
      end,
      private.km_between(from_lat, from_lng, p.lat, p.lng) / p.size, p.id
    limit 8;
  if found then
    return;
  end if;
  return query
    select p.name, p.near, p.lat, p.lng
    from private.places p
    where p.search_key operator(extensions.%) needle
    order by
      round(extensions.similarity(p.search_key, needle)::numeric, 1) desc,
      private.km_between(from_lat, from_lng, p.lat, p.lng) / p.size, p.id
    limit 8;
end;
$$;
revoke execute on function public.search_places (text, double precision, double precision) from public, anon;
grant execute on function public.search_places (text, double precision, double precision) to authenticated;

-- The name of the area at a point: the nearest one within about 3 km, or null.
create function public.area_name_at(at_lat double precision, at_lng double precision)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select p.name
  from private.places p
  where p.is_area and p.lat between at_lat - 0.03 and at_lat + 0.03 and p.lng between at_lng - 0.03 and at_lng + 0.03
  order by private.km_between(at_lat, at_lng, p.lat, p.lng), p.id
  limit 1;
$$;
revoke execute on function public.area_name_at (double precision, double precision) from public, anon;
grant execute on function public.area_name_at (double precision, double precision) to authenticated;
