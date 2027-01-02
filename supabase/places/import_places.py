"""Writes the SQL that fills private.places with Rajasthan's place names from OpenStreetMap. Run it again a few times a
year for newly mapped places; each run replaces the whole list.

    python supabase/places/import_places.py <an empty folder>
    for part in <the folder>/*.sql; do supabase db query --linked -f "$part" || break; done

The first part empties the list, so if a part fails, load all of them again.

OpenStreetMap's data is free under the Open Database Licence, which asks for the credit shown under the search results.
"""

from __future__ import annotations

import json
import math
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

QUERY = """[out:json][timeout:280];
area["ISO3166-2"="IN-RJ"][admin_level=4]->.r;
(
  nwr["place"~"^(city|town|village|suburb|neighbourhood|quarter|locality|hamlet)$"]["name"](area.r);
  nwr["landuse"="residential"]["name"](area.r);
  nwr["shop"="mall"]["name"](area.r);
  nwr["amenity"~"^(hospital|university|college|bus_station|marketplace)$"]["name"](area.r);
  nwr["railway"="station"]["name"](area.r);
  nwr["tourism"="attraction"]["name"](area.r);
  nwr["leisure"="park"]["name"](area.r);
);
out center tags;"""

# Cities people choose in ProCap: a place within 25 km belongs to the city, not to a small town that is nearer.
MAIN_CITIES = {
    "Jaipur": (26.91, 75.79), "Jodhpur": (26.27, 73.01), "Udaipur": (24.58, 73.69),
    "Kota": (25.16, 75.84), "Ajmer": (26.47, 74.63), "Bhiwadi": (28.20, 76.85),
}

# Well-known areas OpenStreetMap has no point for. Each position is the middle of the shops, schools, stops and roads
# there that carry the area's name (January 2027).
EXTRA_AREAS = {
    "Jaipur": {
        "Malviya Nagar": (26.8543, 75.8152), "Raja Park": (26.8970, 75.8276), "C-Scheme": (26.9084, 75.8004),
        "Vidhyadhar Nagar": (26.9562, 75.7810), "Tilak Nagar": (26.8928, 75.8216), "Kalwar Road": (26.9478, 75.7461),
        "Sirsi Road": (26.9217, 75.7367), "Patrakar Colony": (26.8365, 75.7277), "Johari Bazar": (26.9192, 75.8256),
        "MI Road": (26.9167, 75.8092), "Niwaru Road": (26.9568, 75.7418), "Diggi Road": (26.8101, 75.7796),
        "JLN Marg": (26.8671, 75.8078), "Chandpole": (26.9253, 75.8103), "Shastri Nagar": (26.9379, 75.7980),
        "Gandhi Path": (26.9056, 75.7388), "Lal Kothi": (26.8888, 75.7988), "Sanganer": (26.8191, 75.7806),
        "Sikar Road": (26.9726, 75.7726), "Tonk Road": (26.8496, 75.7950), "Ajmer Road": (26.8985, 75.7587),
    },
    "Jodhpur": {
        "Ratanada": (26.2772, 73.0311), "Pal Road": (26.2620, 72.9895), "Mandore": (26.3365, 73.0388),
        "Kudi Bhagtasni": (26.2135, 73.0328), "Jhalamand": (26.2309, 73.0372), "Boranada": (26.1669, 72.9343),
        "Soorsagar": (26.3072, 73.0004), "Mahamandir": (26.3067, 73.0393),
    },
    "Udaipur": {
        "Hiran Magri": (24.5595, 73.7180), "Sukher": (24.6342, 73.7135), "Bhuwana": (24.6184, 73.7145),
        "Ambamata": (24.5877, 73.6764), "Shobhagpura": (24.6067, 73.7078), "Pratap Nagar": (24.5899, 73.7459),
        "Goverdhan Vilas": (24.5404, 73.6894), "Badgaon": (24.6346, 73.6819), "Surajpole": (24.5795, 73.6947),
        "Savina": (24.5435, 73.7101),
    },
    "Kota": {
        "Talwandi": (25.1492, 75.8480), "Mahaveer Nagar": (25.1383, 75.8393), "Vigyan Nagar": (25.1494, 75.8541),
        "Dadabari": (25.1580, 75.8312), "Kunhari": (25.1991, 75.8380), "Rajeev Gandhi Nagar": (25.1508, 75.8509),
        "Landmark City": (25.1986, 75.8306), "Indra Vihar": (25.1391, 75.8454), "Rangbari": (25.1348, 75.8360),
        "Shrinathpuram": (25.1350, 75.8214), "Anantpura": (25.1204, 75.8584),
    },
    "Ajmer": {
        "Vaishali Nagar": (26.4920, 74.6269), "Panchsheel Nagar": (26.5057, 74.6373), "Civil Lines": (26.4748, 74.6379),
        "Adarsh Nagar": (26.4219, 74.6539), "Ramganj": (26.4298, 74.6369), "Madar": (26.4575, 74.6841),
        "Shastri Nagar": (26.4826, 74.6459),
    },
    "Bhiwadi": {"Alwar Bypass Road": (28.1963, 76.8154), "Chopanki": (28.1347, 76.8937)},
}

SIZES = {"city": 100, "town": 20, "suburb": 4, "quarter": 4}
# Some colonies are wrongly mapped as a city or town.
COLONY = re.compile("(colony| nagar| lawn)$", re.IGNORECASE)
PLACES_PER_PART = 4000  # one call to Supabase takes about 1 MB
DEVANAGARI = re.compile("[\u0900-\u097f]")
Place = dict[str, object]


def km(a: tuple[float, float], b: tuple[float, float]) -> float:
    return 111.2 * math.hypot(a[0] - b[0], (a[1] - b[1]) * math.cos(math.radians(a[0])))


def key(name: str) -> str:
    return re.sub(r"[\W_]", "", name.lower())


def at(place: Place) -> tuple[float, float]:
    return place["lat"], place["lng"]


def read(element: dict) -> Place | None:
    tags = element["tags"]
    name = tags["name"].strip()
    name_hi = tags.get("name:hi")
    if DEVANAGARI.search(name):
        name_hi = name_hi or name
        name = tags.get("name:en", name).strip()
    if not 2 <= len(name) <= 80:
        return None
    point = element.get("center", element)
    return {
        "id": f"{element['type']}/{element['id']}", "name": name, "name_hi": name_hi,
        "lat": round(point["lat"], 4), "lng": round(point["lon"], 4),
        "is_area": "place" in tags or tags.get("landuse") == "residential", "size": 1 if COLONY.search(name) else SIZES.get(tags.get("place"), 1),
    }


def without_repeats(places: list[Place]) -> list[Place]:
    """Places often appear twice, as a point and as an outline: of two within 3 km with one name, the bigger stays."""
    kept: dict[str, list[Place]] = {}
    for place in sorted(places, key=lambda p: (-p["size"], not p["is_area"], p["id"])):
        same_name = kept.setdefault(key(place["name"]), [])
        if all(km(at(place), at(other)) > 3 for other in same_name):
            same_name.append(place)
    return [place for same_name in kept.values() for place in same_name]


def add_near(places: list[Place]) -> None:
    towns = [(p["name"], at(p)) for p in places if p["size"] >= 20]
    for place in places:
        city = next((name for name, middle in MAIN_CITIES.items() if km(at(place), middle) < 25), None)
        near = city or min(towns, key=lambda town: km(at(place), town[1]))[0]
        place["near"] = None if near == place["name"] else near


def main() -> None:
    request = urllib.request.Request(
        "https://overpass-api.de/api/interpreter",
        data=urllib.parse.urlencode({"data": QUERY}).encode(),
        headers={"User-Agent": "place-names-import/1.0"},
    )
    with urllib.request.urlopen(request, timeout=300) as response:
        elements = json.load(response)["elements"]
    if len(elements) < 30_000:
        sys.exit(f"Only {len(elements)} places came back, about 41,000 expected. Nothing written; try again later.")
    extras = [
        {"id": f"procap/{key(city)}-{key(name)}", "name": name, "name_hi": None, "lat": lat, "lng": lng, "is_area": True, "size": 4}
        for city, areas in EXTRA_AREAS.items() for name, (lat, lng) in areas.items()
    ]
    places = without_repeats([place for element in elements if (place := read(element))] + extras)
    add_near(places)
    folder = Path(sys.argv[1])
    for start in range(0, len(places), PLACES_PER_PART):
        rows = json.dumps(places[start:start + PLACES_PER_PART], ensure_ascii=False, separators=(",", ":"))
        empty_first = "" if start else "delete from private.places;\n"
        (folder / f"places-{start // PLACES_PER_PART:02}.sql").write_text(f"""{empty_first}insert into private.places (id, name, name_hi, near, lat, lng, is_area, size)
select id, name, name_hi, near, lat, lng, is_area, size
from json_populate_recordset(null::private.places, $places${rows}$places$);
""")
    print(f"{len(places)} places written to {folder}")


if __name__ == "__main__":
    main()
