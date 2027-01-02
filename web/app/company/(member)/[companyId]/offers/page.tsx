import { Card } from "@astryxdesign/core/Card";
import type { CompanyPageProps } from "../../company-pages";
import { Heading } from "@astryxdesign/core/Heading";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../../messages/en";
import { ActionForm } from "../../../../_components/action-form";
import { removeOffer } from "../../actions";
import { companyAccess } from "../../company-access";
import { AddOfferForm } from "../forms";
import { SubmitButton } from "../../../../_components/submit-button";

const m = messages.company;

type Offer = { id: string; kind: keyof typeof m.offerKinds; title: string; starts_on: string; ends_on: string };
// Counts come from company_offer_counts(): only the company's staff may read them.
type OfferCounts = { offer_id: string; view_count: number; opt_in_count: number };

/** Incentives and targets the company gives associates, with how many saw and opted in; each opens who opted in. */
export default async function CompanyOffersPage({ params, base }: CompanyPageProps<PageProps<"/company/[companyId]/offers">>) {
  const { companyId } = await params;
  const home = base ?? `/company/${companyId}`;
  const access = await companyAccess(companyId);
  if (!access) return null; // The layout already says why.
  const [offers, offerCounts] = await Promise.all([
    // ponytail: the latest 100 offers; page them when a company posts more.
    access.supabase
      .from("company_offers")
      .select("id, kind, title, starts_on, ends_on")
      .eq("company_id", companyId)
      .order("starts_on", { ascending: false })
      .limit(100)
      .overrideTypes<Offer[], { merge: false }>(),
    access.supabase.rpc("company_offer_counts", { company: companyId }),
  ]);
  if (offers.error) throw offers.error;
  if (offerCounts.error) throw offerCounts.error;
  const countsByOffer = new Map((offerCounts.data as OfferCounts[]).map((counts) => [counts.offer_id, counts]));
  return (
    <VStack gap={6}>
      <Heading level={1}>{m.offers}</Heading>
      <Card elevation="low" padding={5}>
        <AddOfferForm companyId={companyId} />
      </Card>
      <Card elevation="low" padding={5}>
        <VStack gap={3}>
          {offers.data.length === 0 ? <Text color="secondary">{m.offersEmpty}</Text> : null}
          <List hasDividers>
            {offers.data.map((offer) => (
              <ListItem
                key={offer.id}
                href={`${home}/offers/${offer.id}`}
                label={<Text>{`${m.offerKinds[offer.kind]}: ${offer.title}`}</Text>}
                description={<Text type="supporting">{`${offer.starts_on} – ${offer.ends_on} · ${countsByOffer.get(offer.id)?.view_count ?? 0} / ${countsByOffer.get(offer.id)?.opt_in_count ?? 0} ${m.offerCounts}`}</Text>}
                endContent={
                  <ActionForm action={removeOffer.bind(null, offer.id)}>
                    <SubmitButton variant="ghost" label={m.removeOffer} />
                  </ActionForm>
                }
              />
            ))}
          </List>
        </VStack>
      </Card>
    </VStack>
  );
}
