import { Button } from "@astryxdesign/core/Button";
import type { CompanyPageProps } from "../../../company-pages";
import { Heading } from "@astryxdesign/core/Heading";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { signedInClient, uuidPattern } from "../../../../../../lib/supabase/server";
import { cityName, messages } from "../../../../../../messages/en";
import { ContactForm } from "../../recruit/contact-form";

const m = messages.company;

type Lead = { person_id: string; full_name: string; city: string; interested_at: string };

function single(value: string | string[] | undefined) {
  return typeof value === "string" ? value : "";
}

/** The people who said they are interested in one boost, 20 at a time, each with a contact request form. */
export default async function LeadsPage({ params, searchParams, base }: CompanyPageProps<PageProps<"/company/[companyId]/ads/[boostId]">>) {
  const { companyId, boostId } = await params;
  const home = base ?? `/company/${companyId}`;
  const query = await searchParams;
  const { supabase } = await signedInClient("/company/login");
  if (!uuidPattern.test(companyId) || !uuidPattern.test(boostId)) return <Text>{m.notMember}</Text>;
  const beforeAt = single(query.beforeAt);
  const beforeId = single(query.beforeId);
  const cursorValid = !Number.isNaN(Date.parse(beforeAt)) && uuidPattern.test(beforeId);
  const { data, error } = await supabase.rpc("boost_leads", {
    boost: boostId,
    before_at: cursorValid ? beforeAt : null,
    before_id: cursorValid ? beforeId : null,
  });
  if (error?.code === "42501") return <Text>{m.notMember}</Text>;
  if (error) throw error;
  const leads = data as Lead[];
  const last = leads.at(-1);
  const next =
    leads.length === 20 && last
      ? `${home}/ads/${boostId}?${new URLSearchParams({ beforeAt: last.interested_at, beforeId: last.person_id })}`
      : null;
  return (
    <VStack gap={4}>
      <Button href={`${home}/ads`} variant="ghost" label={m.backToAds} />
      <Heading level={1}>{m.leads}</Heading>
      <Text color="secondary">{m.leadsHint}</Text>
      {leads.length === 0 ? <Text>{m.leadsEmpty}</Text> : null}
      <List hasDividers>
        {leads.map((lead) => (
          <ListItem
            key={lead.person_id}
            align="start"
            label={lead.full_name}
            description={
              <VStack gap={1}>
                <Text color="secondary">{cityName(lead.city) ?? messages.admin.otherCity}</Text>
                <ContactForm companyId={companyId} personId={lead.person_id} />
              </VStack>
            }
          />
        ))}
      </List>
      {next ? <Button href={next} label={m.moreLeads} /> : null}
    </VStack>
  );
}
