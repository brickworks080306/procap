"use client";

import { Button } from "@astryxdesign/core/Button";
import { useLightbox } from "@astryxdesign/core/Lightbox";
import { List, ListItem } from "@astryxdesign/core/List";
import { messages } from "../../../../messages/en";

const m = messages.admin;

export type Lesson = { position: number; title: string; duration_ms: number; url: string | undefined };

/** 61000 ms → "1:01". */
function duration(ms: number) {
  const seconds = Math.round(ms / 1000);
  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`;
}

/** The course's lessons in order; Watch plays one full screen, and the arrows move to the next. */
export function LessonList({ lessons }: { lessons: Lesson[] }) {
  // Only lessons with a link go in the player, so a row's player index skips any whose file could not be signed.
  const playable = lessons.filter((lesson) => lesson.url);
  const player = useLightbox({
    media: playable.map((lesson) => ({ src: lesson.url ?? "", alt: lesson.title, caption: lesson.title, type: "video" as const })),
  });
  return (
    <>
      <List density="compact">
        {lessons.map((lesson) => (
          <ListItem
            key={lesson.position}
            label={`${lesson.position}. ${lesson.title}`}
            description={duration(lesson.duration_ms)}
            endContent={
              lesson.url ? <Button size="sm" label={m.watchLesson} onClick={() => player.open(playable.indexOf(lesson))} /> : undefined
            }
          />
        ))}
      </List>
      {player.element}
    </>
  );
}
