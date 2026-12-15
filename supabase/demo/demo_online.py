"""Online demo project only: loads demo_data.sql onto the person already signed in there with test number
919999900001, then adds photos, bytes and stories, as demo_local.py and demo_stories.py do on the local stack.

    python supabase/demo/demo_online.py load <project ref> <your user id> <folder with me.jpg and p01.jpg ... p10.jpg>
    python supabase/demo/demo_online.py extras <project ref> <your user id> <the same photo folder>
    python supabase/demo/demo_online.py stories <project ref> <your user id> <start time, e.g. 2026-12-10T07:00+05:30>
    python supabase/demo/demo_online.py more <project ref> <your user id> <the same photo folder>
    python supabase/demo/demo_online.py tours <project ref> <your user id>

`more` also adds the Tours tab's videos (demo_videos.txt), shrunk for phones with their covers by shrink_video.swift
(macOS); `tours` redoes just those.

Run from the repo folder after `npx supabase login` and `npx supabase link --project-ref <ref>`. SQL goes through
`supabase db query --remote`; files go through the Storage API with the project's secret key, which this script reads
from the CLI and never prints. Stories and bytes last at most 24 hours from their time, so `stories` dates them from
the given start time (it may be in the future, e.g. the morning of a meeting) and replaces any earlier demo ones.
"""

import json
import secrets
import subprocess
import sys
import tempfile
import urllib.request
import uuid
from pathlib import Path

from demo_local import HERE, demo_sql, jpeg_size, person, post

SHELL = sys.platform == "win32"  # npx is a .cmd file on Windows


def cli(*args: str) -> str:
    result = subprocess.run(["npx", "supabase", *args], capture_output=True, check=False, shell=SHELL)
    if result.returncode != 0:
        sys.exit(result.stderr.decode(errors="replace")[-2000:])
    return result.stdout.decode()


def sql(statements: str) -> list[dict[str, object]]:
    with tempfile.NamedTemporaryFile("w", suffix=".sql", delete=False, encoding="utf-8") as file:
        file.write(statements)
    out = cli("db", "query", "--remote", "--yes", "-f", file.name, "--output-format", "json")
    Path(file.name).unlink()
    return json.loads(out[out.index("{"):]).get("rows", [])


def secret_key(ref: str) -> str:
    keys = json.loads(cli("projects", "api-keys", "--project-ref", ref, "-o", "json"))
    return next(key["api_key"] for key in keys if key["name"] == "service_role")


def uploader(ref: str):
    api, key = f"https://{ref}.supabase.co", secret_key(ref)

    def upload(bucket: str, path: str, data: bytes, content_type: str = "image/jpeg") -> None:
        request = urllib.request.Request(
            f"{api}/storage/v1/object/{bucket}/{path}", data=data, method="POST",
            headers={"apikey": key, "Authorization": f"Bearer {key}", "Content-Type": content_type,
                     "x-upsert": "true", "cache-control": "max-age=31536000"})
        urllib.request.urlopen(request).read()

    return upload


# Points for each person, so levels, badges and the city leaderboard have something to show (and the level 2 that
# community groups need is reached). Spread across all six levels; you land on Bronze.
POINTS = {2: 4300, 3: 380, 4: 1720, 5: 10450, 6: 260, 7: 650, 8: 2900, 9: 220, 10: 1550, 11: 900, 12: 300}


def points_sql(me: str) -> str:
    """Point events as the app awards them: game levels (+10), streak days (+5) and 7-day bonuses (+50), back-dated
    over the last weeks. Points are always rows, never a stored total."""
    rows = []
    for who, total in [*((person(n), t) for n, t in POINTS.items()), (me, 480)]:
        # Each 150 is one 7-day bonus (50), ten streak days (50) and five game levels (50).
        weeks, rest = divmod(total, 150)
        events = [("streak_week", 50)] * weeks + [("streak_day", 5)] * (weeks * 10) + [("game_level", 10)] * (weeks * 5)
        events += [("game_level", 10)] * (rest // 10) + [("streak_day", 5)] * (rest % 10 // 5)
        for index, (source, amount) in enumerate(events):
            rows.append(f"('{who}', '{source}', {amount}, 'demo-{index}', now() - interval '{index * 97} minutes')")
    return ("insert into public.point_events (user_id, source, points, source_key, created_at) values\n  "
            + ",\n  ".join(rows) + "\non conflict do nothing;\n")


def load(ref: str, me: str, photos: Path) -> None:
    upload = uploader(ref)
    demo = demo_sql(me)
    marker = "insert into public.verification_requests"
    sql(demo.replace(marker, points_sql(me) + "\n" + marker, 1))
    statements = [f"""update public.profiles set verified = true, headline = 'Residential broker · Jaipur West',
      bio = 'Plots, resale flats and home loans across Jaipur. Site visits every weekend.',
      company_name = 'Jain Realty', skills = '{{Plots,Resale flats,Home loans}}', experience_years = 6,
      education = 'B.Com, University of Rajasthan', avatar_path = '{me}/avatar' where id = '{me}';"""]
    upload("avatars", f"{me}/avatar", (photos / "me.jpg").read_bytes())

    # The made-up associates' profile photos: free stock portraits (demo_photos.txt).
    for line in (HERE / "demo_photos.txt").read_text().splitlines():
        if " avatar " not in line or line.startswith(("#", person(1))):
            continue
        who, _, url = line.split()
        url = url.replace("w=1200", "w=512").replace("h=1200", "h=512")
        upload("avatars", f"{who}/avatar", urllib.request.urlopen(url).read())
        statements.append(f"update public.profiles set avatar_path = '{who}/avatar' where id = '{who}';")

    statements += post_photo_statements(upload, [1, 2, 5, 6, 13, 14, 9, 18, 4, 11, 7, 15], photos)
    sql("begin;\n" + "\n".join(statements) + "\ncommit;")
    print("Demo data loaded.")


def post_photo_statements(upload, numbers, photos: Path, first_photo: int = 0) -> list[str]:
    """Uploads one of the p01-p10 photos for each demo post and returns the updates that attach them."""
    authors = {row["id"]: row["author_id"] for row in sql(
        "select id::text, author_id::text from public.posts where id::text like 'd1000000-%';")}
    statements = []
    for index, number in enumerate(numbers):
        data = (photos / f"p{(index + first_photo) % 10 + 1:02d}.jpg").read_bytes()
        width, height = jpeg_size(data)
        author = authors[post(number)]
        photo_id = secrets.token_hex(16)
        upload("post-photos", f"{author}/{photo_id}", data)
        upload("post-photos", f"{author}/{photo_id}-preview", data)  # demo previews are the full photo
        entry = json.dumps([{"id": photo_id, "width": width, "height": height}])
        statements.append(f"update public.posts set photos = '{entry}' where id = '{post(number)}';")
    return statements


def extras(ref: str, me: str, photos: Path) -> None:
    """demo_extras.sql (maps, Q&A, saved posts, games, staff and the rest), then photos on its eight new listings."""
    upload = uploader(ref)
    sql((HERE / "demo_extras.sql").read_text(encoding="utf-8").replace(person(1), me))
    statements = post_photo_statements(upload, range(19, 27), photos, first_photo=5)
    sql("begin;\n" + "\n".join(statements) + "\ncommit;")
    print("Demo extras loaded.")


def more(ref: str, me: str, photos: Path) -> None:
    """demo_more.sql (28 more people, posts, communities, companies, chats and Q&A), then photos on 24 of its posts."""
    upload = uploader(ref)
    sql((HERE / "demo_more.sql").read_text(encoding="utf-8").replace(person(1), me))
    photo_posts = [27, 28, 30, 32, 34, 36, 37, 38, 40, 43, 45, 47, 52, 54, 59, 61, 65, 68, 70, 72, 76, 80, 82, 89]
    statements = post_photo_statements(upload, photo_posts, photos)
    sql("begin;\n" + "\n".join(statements) + "\ncommit;")
    print("More demo data loaded.")


def tours(ref: str) -> None:
    """Property tours: the free videos in demo_videos.txt, shrunk for 4G (shrink_video.swift), each with its cover."""
    upload = uploader(ref)
    statements = ["delete from public.tours where author_id::text like 'd0000000-%';"]
    lines = [line for line in (HERE / "demo_videos.txt").read_text().splitlines() if line and not line.startswith("#")]
    with tempfile.TemporaryDirectory() as work:
        for index, line in enumerate(lines):
            url, author, locality, caption = line.split("\t")
            source, small, cover = (Path(work) / f"{index}{suffix}" for suffix in (".mp4", "-small.mp4", ".jpg"))
            request = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            source.write_bytes(urllib.request.urlopen(request).read())
            shrunk = subprocess.run(["swift", str(HERE / "shrink_video.swift"), str(source), str(small), str(cover)],
                                    check=True, capture_output=True, text=True)
            duration_ms = int(shrunk.stdout.split()[-1])
            who = person(int(author))
            name = f"{who}/{secrets.token_hex(16)}"
            upload("tours", f"{name}.mp4", small.read_bytes(), "video/mp4")
            upload("tours", f"{name}.jpg", cover.read_bytes())
            text = caption.replace("'", "''")
            statements.append(
                f"insert into public.tours (author_id, caption, locality, video_path, poster_path, duration_ms, created_at) values "
                f"('{who}', '{text}', '{locality}', '{name}.mp4', '{name}.jpg', {duration_ms}, "
                f"now() - interval '{index * 5} hours');")
    sql("begin;\n" + "\n".join(statements) + "\ncommit;")
    print(f"{len(lines)} tours added.")


def covers(ref: str, photos: Path) -> None:
    """A cover photo for each demo community."""
    upload = uploader(ref)
    groups = [row["id"] for row in sql("select id::text from public.community_groups order by created_at;")]
    statements = []
    for index, group in enumerate(groups):
        path = f"{group}/cover.jpg"
        upload("community-covers", path, (photos / f"p{(index * 2 + 2) % 10 + 1:02d}.jpg").read_bytes())
        statements.append(f"update public.community_groups set cover_path = '{path}' where id = '{group}';")
    sql("begin;\n" + "\n".join(statements) + "\ncommit;")
    print(f"{len(groups)} community covers added.")


def stories(ref: str, me: str, start: str) -> None:
    upload = uploader(ref)
    photos = Path(__file__).parents[3] / "media" / "photos"
    followed = [row["followee_id"] for row in sql(
        f"select followee_id::text from public.follows where follower_id = '{me}' order by created_at;")]
    if not followed:
        sys.exit("Load the demo first: nobody is followed.")
    demo_people = ", ".join(f"'{who}'" for who in {*followed, me})
    statements = [f"delete from public.stories where author_id in ({demo_people});",
                  f"delete from public.bytes where author_id in ({demo_people});"]

    # Stories: one for each person you follow, a second for the first two, and one of yours. The last person's are
    # already seen, so the row shows both a bright outline and a faded one.
    authors = [*followed, *followed[:2], me]
    for index, author in enumerate(authors):
        story_id = uuid.uuid4()
        path = f"{author}/{story_id}.jpg"
        upload("stories", path, (photos / f"p{index % 10 + 1:02d}.jpg").read_bytes())
        at = f"timestamptz '{start}' - interval '{index * 40} minutes'"
        statements.append(f"insert into public.stories (id, author_id, media_path, created_at, expires_at) values "
                          f"('{story_id}', '{author}', '{path}', {at}, {at} + interval '24 hours');")
        if author == followed[-1]:
            statements.append(f"insert into public.story_views (story_id, viewer_id) values ('{story_id}', '{me}');")

    # Bytes for six associates.
    shapes = ["blob", "star", "arch", "ticket", "burst", "blob"]
    for index, who in enumerate([person(n) for n in (2, 4, 5, 6, 8, 10)]):
        path = f"{who}/{uuid.uuid4()}.jpg"
        upload("bytes", path, (photos / f"p{(index + 3) % 10 + 1:02d}.jpg").read_bytes())
        at = f"timestamptz '{start}' - interval '{index} hours'"
        statements.append(f"insert into public.bytes (author_id, media_path, shape, created_at, expires_at) values "
                          f"('{who}', '{path}', '{shapes[index]}', {at}, {at} + interval '24 hours');")
    sql("begin;\n" + "\n".join(statements) + "\ncommit;")
    print(f"{len(authors)} stories and 6 bytes added.")


if __name__ == "__main__":
    command, project, user = sys.argv[1], sys.argv[2], sys.argv[3]
    uuid.UUID(user)
    if command == "load":
        load(project, user, Path(sys.argv[4]))
    elif command == "extras":
        extras(project, user, Path(sys.argv[4]))
        covers(project, Path(sys.argv[4]))
    elif command == "tours":
        tours(project)
    elif command == "more":
        more(project, user, Path(sys.argv[4]))
        tours(project)
        covers(project, Path(sys.argv[4]))
    else:
        stories(project, user, sys.argv[4])
