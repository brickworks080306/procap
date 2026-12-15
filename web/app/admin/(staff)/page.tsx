import { Heading } from "@astryxdesign/core/Heading";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../messages/en";
import { QueueCards, ToolCards } from "./overview-cards";
import { pagesFor, staffSession } from "./staff-access";
import { type QueuePage, waitingCounts } from "./waiting-counts";

const m = messages.admin;

/** The staff home: a greeting, what waits in each queue this role works on, and the other pages it opens. */
export default async function Overview() {
  const { supabase, userId, role } = await staffSession();
  if (!role) return null; // the layout already says this account is not staff
  const [waiting, me] = await Promise.all([
    waitingCounts(),
    supabase.from("profiles").select("full_name").eq("id", userId).maybeSingle<{ full_name: string }>(),
  ]);
  if (me.error) throw me.error;
  const firstName = me.data?.full_name.trim().split(/\s+/)[0];
  const queues = Object.keys(waiting) as QueuePage[];
  const allClear = queues.every((page) => waiting[page] === "0");
  const otherPages = pagesFor[role].filter((page) => !queues.includes(page as QueuePage));
  return (
    <VStack gap={8}>
      <VStack gap={1}>
        <Heading level={1}>{firstName ? `${m.hello}, ${firstName}` : m.overview}</Heading>
        <Text color="secondary">{allClear ? m.allClearLong : m.needsYou}</Text>
      </VStack>
      {queues.length > 0 ? (
        <VStack gap={3}>
          <Heading level={2}>{m.waitingTitle}</Heading>
          <QueueCards waiting={waiting} />
        </VStack>
      ) : null}
      {otherPages.length > 0 ? (
        <VStack gap={3}>
          <Heading level={2}>{m.moreTools}</Heading>
          <ToolCards pages={otherPages} />
        </VStack>
      ) : null}
    </VStack>
  );
}
