import { Collapsible } from "@astryxdesign/core/Collapsible";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { Link } from "@astryxdesign/core/Link";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { Thumbnail } from "@astryxdesign/core/Thumbnail";
import { Token } from "@astryxdesign/core/Token";
import { VStack } from "@astryxdesign/core/VStack";
import { publicFileUrl } from "../../../../lib/supabase/server";
import { messages } from "../../../../messages/en";
import { ActionForm } from "../../../_components/action-form";
import { resolveReports } from "../actions";
import { staffSession } from "../staff-access";
import { SubmitButton } from "../../../_components/submit-button";

const m = messages.admin;

type ReportedItem = {
  subject_type: keyof typeof m.subjectTypes;
  subject_id: string;
  report_count: number;
  first_reported_at: string;
  reasons: (keyof typeof m.reasons)[];
  author_name: string | null;
  content: string;
  held: boolean;
  /** Storage paths: a post's photos (public bucket) or a message's photo or voice note (private, signed below). */
  media: string[];
};

/** One earlier version of a reported post, from post_edit_history(). */
type EarlierVersion = {
  post_id: string;
  old_body: string | null;
  edited_at: string;
  /** How many edits the post has had in all; the same on each of its rows. */
  edit_count: number;
};

const editTime = new Intl.DateTimeFormat("en-IN", { dateStyle: "medium", timeStyle: "short", timeZone: "Asia/Kolkata" });

/** Reported posts, comments and messages, most-reported first, each decided with one button. A post that was edited
 * shows what it said before, so a report is judged on what was reported, not on a later, cleaned-up text. */
export default async function ReportsPage() {
  const { supabase } = await staffSession();
  const { data, error } = await supabase.rpc("moderation_queue");
  if (error?.code === "42501") return <Text>{m.notAllowed}</Text>;
  if (error) throw error;
  const items = data as ReportedItem[];
  const [mediaUrls, history] = await Promise.all([reportedMediaUrls(supabase, items), editHistory(supabase, items)]);
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.reports}</Heading>
      <Text color="secondary">{m.reportsHint}</Text>
      {items.length === 0 ? <Text>{m.reportsEmpty}</Text> : null}
      <List hasDividers>
        {items.map((item) => (
          <ListItem
            key={`${item.subject_type}:${item.subject_id}`}
            align="start"
            label={<Text>{item.content}</Text>}
            description={
              <VStack gap={2}>
                <HStack gap={2} wrap="wrap">
                  <Text color="secondary">
                    {m.subjectTypes[item.subject_type]} · {item.author_name ?? ""} · {item.report_count} {m.reportCount}
                  </Text>
                  {item.reasons.map((reason) => (
                    <Token key={reason} label={m.reasons[reason]} />
                  ))}
                  {item.held ? <Token label={m.held} color="orange" /> : null}
                  <EditHistory item={item} versions={history.get(item.subject_id) ?? []} />
                  {item.media.map((path) => {
                    const url = mediaUrls.get(path);
                    if (!url) return null;
                    // A voice note plays in the browser's own player; Astryx has no audio component.
                    if (path.endsWith(".m4a")) return <audio key={path} controls src={url} aria-label={m.voiceNote} />;
                    return (
                      <Link key={path} href={url} isExternalLink label={m.openPhoto}>
                        <Thumbnail src={url} alt={m.openPhoto} />
                      </Link>
                    );
                  })}
                </HStack>
                <ActionForm action={resolveReports.bind(null, item.subject_type, item.subject_id)}>
                  <HStack gap={2}>
                    <SubmitButton name="action" value="remove" variant="destructive" label={m.remove} />
                    <SubmitButton name="action" value="warn" label={m.warn} />
                    <SubmitButton name="action" value="dismiss" variant="ghost" label={m.dismiss} />
                  </HStack>
                </ActionForm>
              </VStack>
            }
          />
        ))}
      </List>
    </VStack>
  );
}

/** Links to the reported files. Post photos are public; chat files are signed for five minutes with the moderator's
 * own session, which the storage rules allow only while the message has open reports. */
async function reportedMediaUrls(
  supabase: Awaited<ReturnType<typeof staffSession>>["supabase"],
  items: ReportedItem[],
): Promise<Map<string, string>> {
  const urls = new Map<string, string>();
  const chatPaths: string[] = [];
  for (const item of items) {
    for (const path of item.media) {
      if (item.subject_type === "post") urls.set(path, publicFileUrl("post-photos", path));
      else chatPaths.push(path);
    }
  }
  if (chatPaths.length === 0) return urls;
  const { data, error } = await supabase.storage.from("chat-media").createSignedUrls(chatPaths, 300);
  if (error) throw error;
  for (const link of data) {
    if (link.path && link.signedUrl) urls.set(link.path, link.signedUrl);
  }
  return urls;
}

/** The edit count, a warning when the post changed after its first report, and the earlier versions. Open from the
 * start: it is evidence the moderator needs. */
function EditHistory({ item, versions }: { item: ReportedItem; versions: EarlierVersion[] }) {
  if (item.subject_type !== "post" || versions.length === 0) return null;
  const editCount = versions[0].edit_count;
  const editedAfterReport = versions.some((version) => new Date(version.edited_at) > new Date(item.first_reported_at));
  return (
    <VStack gap={2}>
      <HStack gap={2} wrap="wrap">
        <Token label={`${editCount} ${editCount === 1 ? m.editCountOne : m.editCount}`} color="blue" />
        {editedAfterReport ? <Token label={m.editedAfterReport} color="red" /> : null}
      </HStack>
      <Collapsible trigger={m.earlierVersions}>
        <VStack gap={3}>
          {versions.map((version) => (
            <VStack key={version.edited_at} gap={1}>
              <Text>{version.old_body ?? m.noTextVersion}</Text>
              <Text type="supporting">
                {m.replacedAt} {editTime.format(new Date(version.edited_at))}
              </Text>
            </VStack>
          ))}
          {editCount > versions.length ? <Text type="supporting">{m.olderVersionsHidden}</Text> : null}
        </VStack>
      </Collapsible>
    </VStack>
  );
}

/** Earlier versions of the reported posts, by post. One call for the whole queue. */
async function editHistory(
  supabase: Awaited<ReturnType<typeof staffSession>>["supabase"],
  items: ReportedItem[],
): Promise<Map<string, EarlierVersion[]>> {
  const postIds = items.filter((item) => item.subject_type === "post").map((item) => item.subject_id);
  const byPost = new Map<string, EarlierVersion[]>();
  if (postIds.length === 0) return byPost;
  const { data, error } = await supabase.rpc("post_edit_history", { post_ids: postIds });
  if (error) throw error;
  for (const version of data as EarlierVersion[]) {
    byPost.set(version.post_id, [...(byPost.get(version.post_id) ?? []), version]);
  }
  return byPost;
}
