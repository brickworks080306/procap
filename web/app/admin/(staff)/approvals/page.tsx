import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { Thumbnail } from "@astryxdesign/core/Thumbnail";
import { VStack } from "@astryxdesign/core/VStack";
import { publicFileUrl } from "../../../../lib/supabase/server";
import { cityName, messages } from "../../../../messages/en";
import { staffSession } from "../staff-access";
import { BoostReviewForm } from "./review-form";

const m = messages.admin;
const c = messages.company;

type PendingBoost = {
  id: string;
  cities: string[];
  min_level: keyof typeof c.ranks;
  interests: string[];
  starts_on: string;
  ends_on: string;
  budget_paise: number;
  // None for a Gold member's boost of their own post.
  company: { name: string } | null;
  post: { body: string | null; photos: { id: string }[]; author_id: string; author: { full_name: string } };
};

const rupees = new Intl.NumberFormat("en-IN", { style: "currency", currency: "INR", maximumFractionDigits: 2 });

/** Who a boost is for, in words: cities, rank, interests. */
function audience(boost: PendingBoost) {
  const cities = boost.cities.length === 0 ? m.everyCity : boost.cities.map((city) => cityName(city) ?? city).join(", ");
  return [cities, c.ranks[boost.min_level], ...boost.interests].join(" · ");
}

/** Who sent the boost: the company, or the person boosting their own post. */
function by(boost: PendingBoost) {
  return boost.company?.name ?? `${boost.post.author.full_name} · ${m.ownPostBoost}`;
}

/** Boosts waiting for review, oldest first: the post as it will look, its audience, days and budget. */
export default async function ApprovalsPage() {
  const { supabase, role } = await staffSession();
  if (role !== "moderator" && role !== "admin") return <Text>{m.notAllowed}</Text>;
  // ponytail: the oldest 50 waiting; page them when the queue grows.
  const { data, error } = await supabase
    .from("boosts")
    .select(
      "id, cities, min_level, interests, starts_on, ends_on, budget_paise, company:companies(name), post:posts!boosts_post_id_fkey!inner(body, photos, author_id, author:profiles!posts_author_id_fkey(full_name))",
    )
    .eq("status", "pending")
    .order("created_at")
    .limit(50)
    .overrideTypes<PendingBoost[], { merge: false }>();
  if (error) throw error;
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.approvals}</Heading>
      <Text color="secondary">{m.approvalsHint}</Text>
      {data.length === 0 ? <Text>{m.approvalsEmpty}</Text> : null}
      <List hasDividers>
        {data.map((boost) => (
          <ListItem
            key={boost.id}
            align="start"
            label={by(boost)}
            description={
              <VStack gap={2}>
                {boost.post.body ? <Text>{boost.post.body}</Text> : null}
                {boost.post.photos.length > 0 ? (
                  <HStack gap={2} wrap="wrap">
                    {boost.post.photos.map((photo) => (
                      <Thumbnail key={photo.id} src={publicFileUrl("post-photos", `${boost.post.author_id}/${photo.id}-preview`)} alt={by(boost)} />
                    ))}
                  </HStack>
                ) : null}
                <Text color="secondary">
                  {m.boostAudience}: {audience(boost)}
                </Text>
                <Text color="secondary">
                  {boost.starts_on} – {boost.ends_on} · {rupees.format(boost.budget_paise / 100)}
                </Text>
                <BoostReviewForm boostId={boost.id} />
              </VStack>
            }
          />
        ))}
      </List>
    </VStack>
  );
}
