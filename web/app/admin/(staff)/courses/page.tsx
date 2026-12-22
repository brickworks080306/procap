import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { Thumbnail } from "@astryxdesign/core/Thumbnail";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { staffSession } from "../staff-access";
import { LessonList } from "./lesson-list";
import { CourseReviewForm } from "./review-form";

const m = messages.admin;

type PendingCourse = {
  id: string;
  creator_id: string;
  title: string;
  description: string;
  price_paise: number;
  creator: { full_name: string };
  course_lessons: { position: number; title: string; duration_ms: number }[];
};

const rupees = new Intl.NumberFormat("en-IN", { style: "currency", currency: "INR", maximumFractionDigits: 2 });

const folder = (course: PendingCourse) => `${course.creator_id}/${course.id}`;

/** Courses waiting for review, oldest first: cover, creator, price, description, every lesson to watch, the decision. */
export default async function CoursesPage() {
  const { supabase, role } = await staffSession();
  if (role !== "moderator" && role !== "admin") return <Text>{m.notAllowed}</Text>;
  // ponytail: the oldest 50 waiting; page them when the queue grows.
  const { data, error } = await supabase
    .from("courses")
    .select(
      "id, creator_id, title, description, price_paise, creator:profiles!courses_creator_id_fkey(full_name), course_lessons(position, title, duration_ms)",
    )
    .eq("status", "pending")
    .order("created_at")
    .order("position", { referencedTable: "course_lessons" })
    .limit(50)
    .overrideTypes<PendingCourse[], { merge: false }>();
  if (error) throw error;
  // The bucket is private: links are signed as the moderator, whom the storage rules let read every course's files.
  // An hour, so a long course can be watched to the end.
  const paths = data.flatMap((course) => [
    `${folder(course)}/cover.jpg`,
    ...course.course_lessons.map((lesson) => `${folder(course)}/lesson-${lesson.position}.mp4`),
  ]);
  const { data: links, error: linkError } =
    paths.length === 0 ? { data: [], error: null } : await supabase.storage.from("course-files").createSignedUrls(paths, 3600);
  if (linkError) throw linkError;
  const urls = new Map(links.flatMap((link) => (link.path && link.signedUrl ? [[link.path, link.signedUrl] as const] : [])));
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.courses}</Heading>
      <Text color="secondary">{m.coursesHint}</Text>
      {data.length === 0 ? <Text>{m.coursesEmpty}</Text> : null}
      <List hasDividers>
        {data.map((course) => (
          <ListItem
            key={course.id}
            align="start"
            label={course.title}
            description={
              <VStack gap={2}>
                <HStack gap={3} vAlign="center">
                  <Thumbnail src={urls.get(`${folder(course)}/cover.jpg`)} alt={course.title} />
                  <Text color="secondary">
                    {course.creator.full_name} · {course.price_paise === 0 ? m.freeCourse : rupees.format(course.price_paise / 100)}
                  </Text>
                </HStack>
                <Text>{course.description}</Text>
                <LessonList
                  lessons={course.course_lessons.map((lesson) => ({
                    ...lesson,
                    url: urls.get(`${folder(course)}/lesson-${lesson.position}.mp4`),
                  }))}
                />
                <CourseReviewForm courseId={course.id} />
              </VStack>
            }
          />
        ))}
      </List>
    </VStack>
  );
}
