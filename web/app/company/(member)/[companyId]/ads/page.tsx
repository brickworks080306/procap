import { Heading } from "@astryxdesign/core/Heading";
import type { CompanyPageProps } from "../../company-pages";
import { Link } from "@astryxdesign/core/Link";
import { Table } from "@astryxdesign/core/Table";
import { Text } from "@astryxdesign/core/Text";
import { Token } from "@astryxdesign/core/Token";
import { VStack } from "@astryxdesign/core/VStack";
import { signedInClient, uuidPattern } from "../../../../../lib/supabase/server";
import { messages } from "../../../../../messages/en";
import { ActionForm } from "../../../../_components/action-form";
import { stopBoost } from "./actions";
import { BoostForm, NewPostForm } from "./forms";
import { SubmitButton } from "../../../../_components/submit-button";

const m = messages.company;

type CompanyPost = { id: string; body: string | null; created_at: string };
type BoostStatus = keyof typeof m.boostStatus;
type Boost = {
  id: string;
  post_id: string;
  starts_on: string;
  ends_on: string;
  budget_paise: number;
  view_price_paise: number;
  status: BoostStatus;
  review_note: string | null;
  view_count: number;
  reach: number;
  click_count: number;
  lead_count: number;
};

const statusColor: Record<BoostStatus, "default" | "green" | "red" | "gray" | "blue"> = {
  pending: "blue",
  approved: "green",
  rejected: "red",
  stopped: "gray",
  finished: "default",
};

const rupees = new Intl.NumberFormat("en-IN", { style: "currency", currency: "INR", maximumFractionDigits: 2 });
const postDate = new Intl.DateTimeFormat("en-IN", { day: "numeric", month: "short", timeZone: "Asia/Kolkata" });

/** How a post is named in the lists: the start of its text, or "Photo post" and its date. */
function postLabel(post: CompanyPost | undefined) {
  if (!post) return "–";
  const text = post.body?.trim();
  if (!text) return `${m.photoPost} · ${postDate.format(new Date(post.created_at))}`;
  return text.length > 60 ? `${text.slice(0, 60)}…` : text;
}

/** The company's ads: post as the company, boost a post, and each boost's results. */
export default async function AdsPage({ params, base }: CompanyPageProps<PageProps<"/company/[companyId]/ads">>) {
  const { companyId } = await params;
  const home = base ?? `/company/${companyId}`;
  const { supabase, userId } = await signedInClient("/company/login");
  if (!uuidPattern.test(companyId)) return <Text>{m.notMember}</Text>;
  const [membership, posts, boosts] = await Promise.all([
    supabase.from("company_members").select("user_id").eq("company_id", companyId).eq("user_id", userId).maybeSingle(),
    // ponytail: the newest 20 posts to boost; page them when companies post more.
    supabase
      .from("posts")
      .select("id, body, created_at")
      .eq("company_id", companyId)
      .order("created_at", { ascending: false })
      .limit(20)
      .overrideTypes<CompanyPost[], { merge: false }>(),
    // ponytail: the newest 50 boosts; page them when a company runs more.
    supabase
      .from("boosts")
      .select("id, post_id, starts_on, ends_on, budget_paise, view_price_paise, status, review_note, view_count, reach, click_count, lead_count")
      .eq("company_id", companyId)
      .order("created_at", { ascending: false })
      .limit(50)
      .overrideTypes<Boost[], { merge: false }>(),
  ]);
  for (const result of [membership, posts, boosts]) if (result.error) throw result.error;
  // The member list is visible only to the company's own staff, so no row means "not your company".
  if (!membership.data) return <Text>{m.notMember}</Text>;
  const companyPosts = posts.data ?? [];
  const postsById = new Map(companyPosts.map((post) => [post.id, post]));
  const rows = (boosts.data ?? []).map((boost) => ({
    id: boost.id,
    post: postLabel(postsById.get(boost.post_id)),
    status: boost.status,
    reviewNote: boost.review_note,
    days: `${boost.starts_on} – ${boost.ends_on}`,
    budget: rupees.format(boost.budget_paise / 100),
    spend: rupees.format(Math.min(boost.view_count * boost.view_price_paise, boost.budget_paise) / 100),
    views: boost.view_count,
    reach: boost.reach,
    clicks: boost.click_count,
    leads: boost.lead_count,
  }));
  type Row = (typeof rows)[number];
  const header = m.boostColumns;
  const columns = [
    { key: "post", header: header.post },
    {
      key: "status",
      header: header.status,
      renderCell: (row: Row) => (
        <VStack gap={1}>
          <Token label={m.boostStatus[row.status]} color={statusColor[row.status]} />
          {row.reviewNote ? <Text color="secondary">{row.reviewNote}</Text> : null}
          {row.status === "pending" || row.status === "approved" ? (
            <ActionForm action={stopBoost.bind(null, row.id)}>
              <SubmitButton variant="ghost" label={m.stopBoost} />
            </ActionForm>
          ) : null}
        </VStack>
      ),
    },
    { key: "days", header: header.days },
    { key: "budget", header: header.budget },
    { key: "spend", header: header.spend },
    { key: "views", header: header.views },
    { key: "reach", header: header.reach },
    { key: "clicks", header: header.clicks },
    {
      key: "leads",
      header: header.leads,
      renderCell: (row: Row) => <Link href={`${home}/ads/${row.id}`}>{String(row.leads)}</Link>,
    },
  ];
  return (
    <VStack gap={6}>
      <VStack gap={2}>
        <Heading level={1}>{m.ads}</Heading>
        <Text color="secondary">{m.adsHint}</Text>
      </VStack>

      <VStack gap={3}>
        <Heading level={2}>{m.newPost}</Heading>
        <NewPostForm companyId={companyId} />
      </VStack>

      <VStack gap={3}>
        <Heading level={2}>{m.boostPost}</Heading>
        {companyPosts.length === 0 ? (
          <Text>{m.noPostsToBoost}</Text>
        ) : (
          <BoostForm companyId={companyId} posts={companyPosts.map((post) => ({ value: post.id, label: postLabel(post) }))} />
        )}
      </VStack>

      <VStack gap={3}>
        <Heading level={2}>{m.boosts}</Heading>
        {rows.length === 0 ? <Text>{m.boostsEmpty}</Text> : <Table data={rows} columns={columns} idKey="id" />}
      </VStack>
    </VStack>
  );
}
