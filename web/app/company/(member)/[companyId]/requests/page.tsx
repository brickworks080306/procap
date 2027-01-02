import { Button } from "@astryxdesign/core/Button";
import type { CompanyPageProps } from "../../company-pages";
import { Heading } from "@astryxdesign/core/Heading";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { signedInClient, uuidPattern } from "../../../../../lib/supabase/server";
import { messages } from "../../../../../messages/en";

const m = messages.company;

type SentRequest = { request_id: string; person_name: string; message: string; created_at: string; answer: keyof typeof m.answers };

/** The company's contact requests, newest first, with this month's count. A decline shows as no answer. */
export default async function RequestsPage({ params, searchParams, base }: CompanyPageProps<PageProps<"/company/[companyId]/requests">>) {
  const { companyId } = await params;
  const home = base ?? `/company/${companyId}`;
  const { beforeAt, beforeId } = await searchParams;
  const { supabase } = await signedInClient("/company/login");
  if (!uuidPattern.test(companyId)) return <Text>{m.notMember}</Text>;
  const cursor = typeof beforeAt === "string" && typeof beforeId === "string" && uuidPattern.test(beforeId) ? { beforeAt, beforeId } : null;
  const [requests, quota] = await Promise.all([
    supabase.rpc("company_contact_requests", {
      company: companyId,
      before_at: cursor?.beforeAt ?? null,
      before_id: cursor?.beforeId ?? null,
    }),
    supabase.rpc("company_contact_quota", { company: companyId }).single<{ used: number; monthly_limit: number }>(),
  ]);
  if (requests.error?.code === "42501") return <Text>{m.notMember}</Text>;
  if (requests.error) throw requests.error;
  if (quota.error) throw quota.error;
  const sent = requests.data as SentRequest[];
  const last = sent.at(-1);
  const next =
    sent.length === 20 && last
      ? `${home}/requests?${new URLSearchParams({ beforeAt: last.created_at, beforeId: last.request_id })}`
      : null;
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.requestsSent}</Heading>
      <Text color="secondary">
        {quota.data.used} {m.requestsUsed} {quota.data.monthly_limit}
      </Text>
      {sent.length === 0 ? <Text>{m.requestsEmpty}</Text> : null}
      <List hasDividers>
        {sent.map((request) => (
          <ListItem key={request.request_id} label={request.person_name} description={<Text type="supporting">{`${m.answers[request.answer]} · ${request.message}`}</Text>} />
        ))}
      </List>
      {next ? <Button href={next} label={m.moreAssociates} /> : null}
    </VStack>
  );
}
