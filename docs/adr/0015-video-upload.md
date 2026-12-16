# 0015: Video upload for tours and stories

Date: 2026-12-16. Status: accepted.

## Decision

People post their own property tours (Tours tab, Add tour, or Video tour in the + menu) and video stories (Add to your
story: Record a video or Video from gallery). For now the videos live in Supabase Storage, in the existing `tours`
(public) and `stories` (private) buckets, not in Bunny Stream as the architecture plans: Bunny is paid, and the free
tier is enough for the demo and the first few thousand people. Moving to Bunny later changes only where the app uploads
and the links it reads; the tables keep a path per video.

## How

- The phone records at most 60 seconds (the camera stops there) and refuses a longer video from the gallery. On Android
  and iOS, `video_compress` re-encodes it to at most 480 × 640, which also drops where it was filmed, and takes its first
  frame as the tour's cover. Browsers cannot re-encode, so the web demo uploads the file as it is if it fits.
- The buckets refuse anything over 25 MB; a 60-second 480p clip is about 5 to 8 MB.
- A tour's id is made on the phone before upload. Its files go to `<person>/<tour id>.mp4` and `.jpg`, and the insert rule
  accepts only those names, so a tour can only point at its author's own files. A failed upload keeps the screen and its
  id: Try again finishes the same tour, reusing whatever already went up.
- A story's media path ends in `.jpg` or `.mp4`; the app plays an `.mp4` as a video and fills the story's bar in step
  with it.
- A tour also saves its video's length (`duration_ms`, 1 to 61 seconds), which the Tours ranking divides watch time by.
- Authors may remove their own tours; nobody edits one. At most 10 tours a day per person.

## Why not

- Bunny Stream now: paid, and needs a BrickBytes account; its adaptive quality matters once many people watch on weak
  networks. Revisit before launch or at about 10,000 people.
- Uploading full-size phone video: a minute of 1080p is about 100 MB, too much for 4G and for the free storage.
