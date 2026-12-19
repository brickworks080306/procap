import { Avatar } from "@astryxdesign/core/Avatar";
import { Card } from "@astryxdesign/core/Card";
import { Grid } from "@astryxdesign/core/Grid";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { ProgressBar } from "@astryxdesign/core/ProgressBar";
import { Text } from "@astryxdesign/core/Text";
import { Token } from "@astryxdesign/core/Token";
import { VStack } from "@astryxdesign/core/VStack";
import { publicFileUrl } from "../../../../lib/supabase/server";
import { cityName, messages } from "../../../../messages/en";
import { companyAccess } from "../company-access";
import { companyPageHref, type CompanyPageProps } from "../company-pages";
import { ActionCard, ReadySteps, StatCard } from "../overview-parts";

const m = messages.company;

type BoostTotals = { status: string; ends_on: string; view_count: number; lead_count: number };

function todayInIndia() {
  return new Date().toLocaleDateString("en-CA", { timeZone: "Asia/Kolkata" });
}

/** The company's home: how it is doing, what is running, what to finish, and shortcuts to its main jobs. */
export default async function CompanyOverview({ params, base }: CompanyPageProps<PageProps<"/company/[companyId]">>) {
  const { companyId } = await params;
  const home = base ?? `/company/${companyId}`;
  const access = await companyAccess(companyId);
  if (!access) return null; // The layout already says why.
  const { supabase, company, role } = access;
  const today = todayInIndia();
  const [boosts, quota, projects, liveOffers, anyOffer] = await Promise.all([
    // ponytail: totals over the newest 200 boosts; precompute them when a company runs more.
    supabase
      .from("boosts")
      .select("status, ends_on, view_count, lead_count")
      .eq("company_id", companyId)
      .order("created_at", { ascending: false })
      .limit(200)
      .overrideTypes<BoostTotals[], { merge: false }>(),
    supabase.rpc("company_contact_quota", { company: companyId }).single<{ used: number; monthly_limit: number }>(),
    supabase.from("company_projects").select("id", { count: "exact", head: true }).eq("company_id", companyId),
    supabase.from("company_offers").select("id", { count: "exact", head: true }).eq("company_id", companyId).gte("ends_on", today),
    supabase.from("company_offers").select("id").eq("company_id", companyId).limit(1),
  ]);
  for (const result of [boosts, quota, projects, liveOffers, anyOffer]) if (result.error) throw result.error;
  if (!quota.data) throw new Error("company_contact_quota returned no row");
  const { used, monthly_limit: monthlyLimit } = quota.data;

  const allBoosts = boosts.data ?? [];
  const adViews = allBoosts.reduce((sum, boost) => sum + boost.view_count, 0);
  const leads = allBoosts.reduce((sum, boost) => sum + boost.lead_count, 0);
  const runningAds = allBoosts.filter((boost) => boost.status === "approved" && boost.ends_on >= today).length;
  const projectCount = projects.count ?? 0;
  const href = (page: Parameters<typeof companyPageHref>[1]) => companyPageHref(home, page);
  const steps = [
    { label: m.steps.logo, isDone: company.logo_path !== null, href: href("profile") },
    { label: m.steps.about, isDone: (company.about ?? "").trim() !== "", href: href("profile") },
    { label: m.steps.project, isDone: projectCount > 0, href: href("profile") },
    { label: m.steps.offer, isDone: (anyOffer.data ?? []).length > 0, href: href("offers") },
    { label: m.steps.ad, isDone: allBoosts.length > 0, href: href("ads") },
  ];
  const stepsDone = steps.filter((step) => step.isDone).length;
  const logoUrl = company.logo_path ? publicFileUrl("company-logos", company.logo_path) : undefined;

  return (
    <VStack gap={8}>
      <Card variant="purple" elevation="med" padding={6}>
        <HStack gap={5} vAlign="center" wrap="wrap">
          <Avatar src={logoUrl} name={company.name} size={72} tooltip={false} />
          <VStack gap={2}>
            <HStack gap={3} vAlign="center" wrap="wrap">
              <Heading level={1} type="display-3">
                {company.name}
              </Heading>
              <Token label={m.roles[role]} color={role === "owner" ? "purple" : "blue"} />
            </HStack>
            <Text color="secondary">
              {cityName(company.city) ?? company.city} · {m.welcome}
            </Text>
          </VStack>
        </HStack>
      </Card>

      <Grid columns={{ minWidth: 220, repeat: "fill" }} gap={4}>
        <StatCard variant="purple" icon="followers" value={company.follower_count} label={m.stats.followers} hint={m.stats.followersHint} />
        <StatCard variant="blue" icon="views" value={adViews} label={m.stats.adViews} hint={m.stats.adViewsHint} />
        <StatCard variant="green" icon="leads" value={leads} label={m.stats.leads} hint={m.stats.leadsHint} />
        <StatCard
          variant="orange"
          icon="requests"
          value={used}
          label={m.stats.requests}
          hint={`${m.stats.requestsHint} ${monthlyLimit}`}
        >
          <ProgressBar value={used} max={monthlyLimit} label={m.stats.requests} isLabelHidden variant="warning" />
        </StatCard>
      </Grid>

      <Grid columns={{ minWidth: 320, repeat: "fit" }} gap={6}>
        <Card elevation="low" padding={5}>
          <VStack gap={4}>
            <Heading level={2}>{m.running}</Heading>
            <HStack gap={3} vAlign="center">
              <Token label={String(liveOffers.count ?? 0)} color="teal" size="lg" />
              <Text>{m.runningOffers}</Text>
            </HStack>
            <HStack gap={3} vAlign="center">
              <Token label={String(runningAds)} color="blue" size="lg" />
              <Text>{m.runningAds}</Text>
            </HStack>
            <HStack gap={3} vAlign="center">
              <Token label={String(projectCount)} color="purple" size="lg" />
              <Text>{m.projectsCount}</Text>
            </HStack>
          </VStack>
        </Card>

        <Card elevation="low" padding={5}>
          <VStack gap={3}>
            <Heading level={2}>{m.gettingStarted}</Heading>
            <Text size="sm" color="secondary">
              {stepsDone === steps.length ? m.allSet : m.gettingStartedHint}
            </Text>
            <ReadySteps steps={steps} />
          </VStack>
        </Card>
      </Grid>

      <VStack gap={4}>
        <Heading level={2}>{m.quickActions}</Heading>
        <Grid columns={{ minWidth: 220, repeat: "fill" }} gap={4}>
          <ActionCard href={href("recruit")} icon="hire" label={m.actions.hire.label} hint={m.actions.hire.hint} />
          <ActionCard href={href("ads")} icon="advertise" label={m.actions.advertise.label} hint={m.actions.advertise.hint} />
          <ActionCard href={href("offers")} icon="offer" label={m.actions.offer.label} hint={m.actions.offer.hint} />
          <ActionCard href={href("profile")} icon="project" label={m.actions.project.label} hint={m.actions.project.hint} />
        </Grid>
      </VStack>
    </VStack>
  );
}
