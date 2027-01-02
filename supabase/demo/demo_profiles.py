"""Online demo project only, after demo_bulk.py: a profile picture for every made-up associate, and followers, posts,
thoughts, stories and bytes around the demo person who signs in with 9999900001.

    python supabase/demo/demo_profiles.py <project ref>

The pictures are in demo_profile_media.txt. Each face is used once, for the people seen most; everyone else gets a
picture of a home or the city, as many people do.
"""

from __future__ import annotations

import json
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from demo_bulk import download, photo_entry, text
from demo_local import HERE
from demo_online import sql, uploader

WOMEN = {10, 12, *range(14, 41, 2)}  # of the 40 people in demo_data.sql and demo_more.sql


def is_woman(person_id: str) -> bool:
    number = int(person_id[-12:])
    return number % 2 == 1 if person_id.startswith("d5") else number in WOMEN


def avatars(upload, lines: list[list[str]]) -> None:
    people = [row["id"] for row in sql("""
        select p.id::text from public.profiles p
        left join (select author_id, count(*) n from public.post_comments group by 1) c on c.author_id = p.id
        where p.id::text ~ '^d[05]000000-' and p.avatar_path is null
        order by p.id::text like 'd5%', not exists (select 1 from public.stories s where s.author_id = p.id),
          not exists (select 1 from public.tours t where t.author_id = p.id),
          not exists (select 1 from public.posts o where o.author_id = p.id and o.photos <> '[]'), coalesce(c.n, 0) desc, p.id;""")]
    faces = {kind: [line[1] for line in lines if line[0] == kind] for kind in ("man", "woman")}
    bulk = (HERE / "demo_bulk_media.txt").read_text().splitlines()
    links = [link for line in bulk if line.startswith("photos") for link in line.split("\t")[5:]]
    links += [link for line in lines if line[0] == "post" for link in line[4:]]
    places = [link.replace("w=1080", f"fit=crop&crop={side}&w=256&h=256") for side in ("center", "left,top", "right,bottom") for link in links]
    with ThreadPoolExecutor(8) as pool:
        pictures = dict(zip(places, pool.map(download, places)))

        def give(item: tuple[int, str, str | None]) -> None:
            index, person_id, face = item
            upload("avatars", f"{person_id}/avatar", download(face) if face else pictures[places[index % len(places)]])

        work = []
        for index, person_id in enumerate(people):
            left = faces["woman" if is_woman(person_id) else "man"]
            work.append((index, person_id, left.pop(0) if left else None))
        list(pool.map(give, work))
    sql("update public.profiles set avatar_path = id || '/avatar' where id::text ~ '^d[05]000000-' and avatar_path is null;")
    print(f"{len(people)} profile pictures added.")


def own_posts(upload, me: str, lines: list[list[str]]) -> None:
    statements = ["set local session_replication_role = replica;"]  # no points or daily limit
    with tempfile.TemporaryDirectory() as folder:
        for number, (_, locality, lakh, caption, *urls) in enumerate((line for line in lines if line[0] == "post"), 1):
            photos = json.dumps([photo_entry(upload, me, url, Path(folder)) for url in urls])
            listing = ("null", "null") if lakh == "-" else ("'listing'", f"{lakh}00000::bigint * 100")
            statements.append(
                "insert into public.posts (id, author_id, kind, body, photos, listing_kind, price_paise, locality, city, created_at) "
                f"values ('d5400000-0000-4000-8000-{number:012d}', '{me}', 'post', {text(caption)}, '{photos}', {listing[0]}, "
                f"{listing[1]}, {text(locality)}, 'jaipur', now() - interval '{number * 37 - 30} hours') on conflict do nothing;")
    sql("begin;\n" + "\n".join(statements) + "\ncommit;")
    print(f"{len(statements) - 1} photo posts added.")


def stories_and_bytes(upload, me: str, lines: list[list[str]]) -> None:
    """Three stories and a byte of the demo person's own; the rest from people they follow."""
    friends = [row["id"] for row in sql(f"""select p.id::text from public.follows f join public.profiles p on p.id = f.followee_id
        where f.follower_id = '{me}' and p.id::text like 'd5%' order by f.created_at desc limit 40;""")]
    shapes = ["blob", "star", "arch", "ticket", "burst"]
    statements = []
    for kind, bucket, prefix, mine, first in (("story", "stories", "d7000000", 3, 0), ("byte", "bytes", "d7100000", 1, 8)):
        for index, (_, url) in enumerate(line for line in lines if line[0] == kind):
            author = me if index < mine else friends[first + (index - mine) % 20]
            row_id = f"{prefix}-0000-4000-8000-{index + 1:012d}"
            path = f"{author}/{row_id}.jpg"
            upload(bucket, path, download(url))
            shape = ("shape, ", f"'{shapes[index % 5]}', ") if kind == "byte" else ("", "")
            statements.append(f"insert into public.{bucket} (id, author_id, media_path, {shape[0]}created_at) values "
                              f"('{row_id}', '{author}', '{path}', {shape[1]}now()) on conflict do nothing;")
    sql("begin;\nset local session_replication_role = replica;\n" + "\n".join(statements) + "\ncommit;")
    print(f"{len(statements)} stories and bytes added.")


if __name__ == "__main__":
    put = uploader(sys.argv[1])
    media = [line.split("\t") for line in (HERE / "demo_profile_media.txt").read_text().splitlines() if not line.startswith("#")]
    sql((HERE / "demo_profiles.sql").read_text(encoding="utf-8"))
    demo_person = sql("select id::text from auth.users where phone = '919999900001';")[0]["id"]
    own_posts(put, demo_person, media)
    stories_and_bytes(put, demo_person, media)
    avatars(put, media)
    sql((HERE / "demo_profiles_team.sql").read_text(encoding="utf-8"))
    sql((HERE / "demo_profiles_activity.sql").read_text(encoding="utf-8"))
    sql("select demo.stories_day();")
