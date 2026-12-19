import { Avatar } from "@astryxdesign/core/Avatar";
import type { CompanyPageProps } from "../../../company-pages";
import { Card } from "@astryxdesign/core/Card";
import { Heading } from "@astryxdesign/core/Heading";
import { Link } from "@astryxdesign/core/Link";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { notFound } from "next/navigation";
import { uuidPattern } from "../../../../../../lib/supabase/server";
import { messages } from "../../../../../../messages/en";
import { companyAccess } from "../../../company-access";

const m = messages.company;

type OptIn = { user_id: string; full_name: string; opted_in_at: string };

/** One offer and the associates who opted in to it, newest first. Only the company's staff may see who. */
export default async function OfferOptInsPage({ params, base }: CompanyPageProps<PageProps<"/company/[companyId]/offers/[offerId]">>) {
  const { companyId, offerId } = await params;
  const home = base ?? `/company/${companyId}`;
  if (!uuidPattern.test(offerId)) notFound();
  const access = await companyAccess(companyId);
  if (!access) return null; // The layout already says why.
  const [offer, people] = await Promise.all([
    access.supabase.from("company_offers").select("title").eq("id", offerId).eq("company_id", companyId).maybeSingle(),
    access.supabase.rpc("offer_opt_in_people", { offer: offerId }),
  ]);
  if (offer.error) throw offer.error;
  if (!offer.data) notFound();
  if (people.error) throw people.error;
  const optIns = people.data as OptIn[];
  return (
    <VStack gap={6}>
      <Link href={`${home}/offers`}>{m.backToOffers}</Link>
      <VStack gap={2}>
        <Heading level={1}>{offer.data.title}</Heading>
        <Text color="secondary">{m.optedIn}</Text>
      </VStack>
      <Card elevation="low" padding={5}>
        {optIns.length === 0 ? (
          <Text color="secondary">{m.optedInNone}</Text>
        ) : (
          <List hasDividers>
            {optIns.map((person) => (
              <ListItem
                key={person.user_id}
                startContent={<Avatar name={person.full_name} size={40} tooltip={false} />}
                label={person.full_name}
                description={new Date(person.opted_in_at).toLocaleDateString("en-IN", { dateStyle: "medium" })}
              />
            ))}
          </List>
        )}
      </Card>
    </VStack>
  );
}
