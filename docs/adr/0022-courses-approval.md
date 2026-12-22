# 0022: Courses are reviewed by the ProCap team before anyone else sees them

Date: 2026-12-22. Status: accepted.

## Context

Platinum members (level 5) can sell courses. Utkarsh asked that every new course first go to the admin panel, and
show in the app only once the team approves it. Rashika's course engine (buying, quizzes, certificates) is not built
yet; Utkarsh chose to build the basics now: a course with a cover and short video lessons, found from Explore.

## Decision

- **Tables:** `courses` (name, what people learn, price in paise, status pending / approved / rejected, the team's
  reason) and `course_lessons` (1 to 20 per course, in order). Nobody writes them directly:
  `submit_course()` checks the account, level 5 or above, at most 3 a day, and that the cover and every lesson video
  are uploaded; `review_course()` is for moderators and admins, needs a reason to reject, refuses a reviewer's own
  course, is audited and tells the creator.
- **Who sees what:** a course waiting or rejected is seen only by its creator and the staff. An approved course is
  seen by everyone signed in while its creator's account is active.
- **Files:** the private `course-files` bucket, `<creator>/<course>/cover.jpg` and `lesson-<n>.mp4`, opened with
  links that last an hour. Readers get the cover of an approved course, and its lessons only when it is free; a paid
  course's lessons stay locked until buying arrives. Uploads take only those file names and cannot overwrite, so
  nothing unreviewed reaches readers and an approved video cannot be swapped.
- **Lessons** are recorded or chosen like tours, at 480p, but run up to 5 minutes and 50 MB each (decided by Utkarsh,
  2026-12-22: a minute is too short to teach). 50 MB is the largest file the free Supabase plan takes. Tours and
  stories stay at 60 seconds.
- **Changes:** a course cannot be edited. The creator removes it (its files are queued for deletion) and sends a new
  one, which is reviewed again.

## Consequences

- Rashika's buying, quizzes and certificates build on these tables rather than a second copy.
- Longer lessons, protected paid lessons (DRM against downloading and screen recording) and smooth playback on weak
  4G need a video service such as Bunny Stream, which costs money; Utkarsh will decide on it later.
- 20 lessons of 50 MB is 1 GB a course at most, the free tier's whole storage; this setup is for the demo, not launch.
