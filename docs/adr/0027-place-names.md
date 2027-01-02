# 0027: Place names from our own copy of OpenStreetMap

Date: 2027-01-02. Status: accepted.

## Context

Adding a location to a post meant moving the map by hand; a typed area name was only a label. People want to type
"Jagatpura" and have the pin go there, and to have the area's name filled in when they move the pin.

The free public OpenStreetMap search servers do not fit: Nominatim's rules forbid search while typing and allow one
request a second for the whole app, and Photon's server is for occasional use only. Google's service costs money per
search.

## Decision

- `private.places` holds about 41,000 names from OpenStreetMap: every city, town, village and mapped colony in
  Rajasthan, and landmarks such as malls, hospitals, stations and parks. `supabase/places/import_places.py` fetches
  them and replaces the list; run it a few times a year.
- The script adds well-known areas OpenStreetMap has no point for (Malviya Nagar, C-Scheme, Talwandi and others).
  Each position is the middle of the mapped shops, schools, stops and roads that carry the area's name.
- `search_places()` matches English or Hindi letters, ignores spaces and dashes, allows small spelling mistakes and
  puts places near the map first. `area_name_at()` names the nearest area within about 3 km.
- Searches and pins never leave ProCap and are not stored.
- The results show "Place names from OpenStreetMap", as its licence (ODbL) asks.

## Consequences

- No cost per search, no outside service to fail or limit us, and it works for 10 lakh people with two indexes.
- Only Rajasthan is covered. A new state is a wider area in the script's query, and its main cities and missing areas.
- New colonies appear only after someone maps them; people can always move the map and type a name.
