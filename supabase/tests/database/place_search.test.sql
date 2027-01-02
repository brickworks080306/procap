-- Finding a place by name, and naming the area at a point.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

delete from private.places;
insert into private.places (id, name, name_hi, near, lat, lng, is_area, size) values
  ('t1', 'C-Scheme', null, 'Jaipur', 26.908, 75.800, true, 4),
  ('t2', 'Jagatpura', 'जगतपुरा', 'Jaipur', 26.830, 75.860, true, 4),
  ('t3', 'Jagatpura Mall', null, 'Jaipur', 26.831, 75.861, false, 1),
  ('t4', 'Kota', 'कोटा', null, 25.160, 75.840, true, 100),
  ('t5', 'Kota', null, 'Dausa', 26.900, 76.300, true, 1),
  ('t6', 'Gopalpura', null, 'Jaipur', 26.870, 75.790, true, 4),
  ('t7', 'Gopalpura', null, 'Churu', 28.110, 74.900, true, 1);

set local role authenticated;
select results_eq($$select name from public.search_places('c scheme', 26.91, 75.79)$$, array['C-Scheme'], 'spaces and dashes do not matter');
select results_eq($$select name from public.search_places('JAGAT', 26.91, 75.79)$$, array['Jagatpura', 'Jagatpura Mall'], 'the start of a name is enough');
select results_eq($$select name from public.search_places('mall', 26.91, 75.79)$$, array['Jagatpura Mall'], 'any part of a name is found');
select results_eq($$select name from public.search_places('जगतपुरा', 26.91, 75.79)$$, array['Jagatpura'], 'typing in Hindi works');
select results_eq($$select near from public.search_places('gopalpura', 26.91, 75.79)$$, array['Jaipur', 'Churu'], 'the nearest place of that name comes first');
select results_eq($$select lat from public.search_places('kota', 26.91, 75.79)$$, array[25.16, 26.9]::double precision[], 'a city comes before a nearer village of the same name');
select results_eq($$select name from public.search_places('jagatpra', 26.91, 75.79) limit 1$$, array['Jagatpura'], 'a misspelt name is still found');
select is_empty($$select * from public.search_places('%%%', 26.91, 75.79)$$, 'wildcards alone find nothing');
select is(public.area_name_at(26.8312, 75.8612), 'Jagatpura', 'a pin is named after its area, not a nearer landmark');
select is(public.area_name_at(27.5, 73.0), null, 'a pin far from any known area has no name');
select throws_ok('select * from private.places', '42501', null, 'the table itself cannot be read');
set local role anon;
select throws_ok($$select * from public.search_places('kota', 26.91, 75.79)$$, '42501', null, 'visitors cannot search');
select throws_ok('select public.area_name_at(26.83, 75.86)', '42501', null, 'visitors cannot look up an area');
reset role;

select * from finish();
rollback;
