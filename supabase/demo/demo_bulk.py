"""Online demo project only: 5,200 more made-up associates with posts, photos, property tours, likes and comments.

    python supabase/demo/demo_bulk.py <project ref>

Run it once, after demo_online.py and linked the same way (macOS: it uses sips and shrink_video.swift). It loads
demo_bulk.sql, adds the photos and videos in demo_bulk_media.txt, then loads demo_bulk_activity.sql.
"""

import json
import secrets
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

from demo_local import HERE, jpeg_size
from demo_online import sql, uploader


def text(value: str) -> str:
    return "null" if value == "-" else "'" + value.replace("'", "''") + "'"


def download(url: str) -> bytes:
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})).read()


def photo_entry(upload, author: str, url: str, work: Path) -> dict[str, object]:
    full, preview = work / "photo.jpg", work / "preview.jpg"
    full.write_bytes(download(url))
    width, height = jpeg_size(full.read_bytes())
    # The app's previews are 540 on the shorter side; sips sizes by the longer one.
    longest = round(540 * max(width, height) / min(width, height))
    subprocess.run(["sips", "-Z", str(longest), str(full), "--out", str(preview)], check=True, capture_output=True)
    photo_id = secrets.token_hex(16)
    upload("post-photos", f"{author}/{photo_id}", full.read_bytes())
    upload("post-photos", f"{author}/{photo_id}-preview", preview.read_bytes())
    return {"id": photo_id, "width": width, "height": height}


def tour_files(upload, author: str, url: str, work: Path) -> tuple[str, int]:
    source, small, cover = work / "tour.mp4", work / "small.mp4", work / "cover.jpg"
    source.write_bytes(download(url))
    shrunk = subprocess.run(["swift", str(HERE / "shrink_video.swift"), str(source), str(small), str(cover)],
                            check=True, capture_output=True, text=True)
    name = f"{author}/{secrets.token_hex(16)}"
    upload("tours", f"{name}.mp4", small.read_bytes(), "video/mp4")
    upload("tours", f"{name}.jpg", cover.read_bytes())
    return name, int(shrunk.stdout.split()[-1])


def media(ref: str) -> None:
    """One photo post or tour each for people who have not posted, in the city the picture is about."""
    upload = uploader(ref)
    authors: dict[str, list[str]] = {}
    for row in sql("""select p.id::text, p.city from public.profiles p where p.id::text like 'd5000000-%'
        and not exists (select 1 from public.posts where author_id = p.id) order by p.id limit 1000;"""):
        authors.setdefault(row["city"], []).append(row["id"])
    lines = [line.split("\t") for line in (HERE / "demo_bulk_media.txt").read_text().splitlines() if line[:1] not in "#"]
    statements = []
    with tempfile.TemporaryDirectory() as folder:
        for number, (kind, city, locality, lakh, caption, *urls) in enumerate(lines, 1):
            author = authors[city].pop(0)
            posted = f"now() - interval '{number * 97 % 9000} minutes'"  # spread over the last six days
            if kind == "photos":
                photos = json.dumps([photo_entry(upload, author, url, Path(folder)) for url in urls])
                listing = ("null", "null") if lakh == "-" else ("'listing'", f"{lakh}00000::bigint * 100")
                statements.append(
                    "insert into public.posts (id, author_id, kind, body, photos, listing_kind, price_paise, locality, created_at) "
                    f"values ('d5200000-0000-4000-8000-{number:012d}', '{author}', 'post', {text(caption)}, '{photos}', "
                    f"{listing[0]}, {listing[1]}, {text(locality)}, {posted});")
            else:
                name, duration_ms = tour_files(upload, author, urls[0], Path(folder))
                statements.append(
                    "insert into public.tours (author_id, caption, locality, video_path, poster_path, duration_ms, created_at) "
                    f"values ('{author}', {text(caption)}, {text(locality)}, '{name}.mp4', '{name}.jpg', {duration_ms}, {posted});")
    sql("begin;\n" + "\n".join(statements) + "\ncommit;")
    print(f"{len(lines)} photo posts and tours added.")


if __name__ == "__main__":
    project = sys.argv[1]
    if sql("select 1 from public.posts where id::text like 'd5200000-%' limit 1;"):
        sys.exit("The bulk demo is already loaded.")
    sql((HERE / "demo_bulk.sql").read_text(encoding="utf-8"))
    media(project)
    sql((HERE / "demo_bulk_activity.sql").read_text(encoding="utf-8"))
    print("Bulk demo loaded.")
