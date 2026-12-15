import { Avatar } from "@astryxdesign/core/Avatar";
import { Button } from "@astryxdesign/core/Button";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { publicFileUrl, signedInClient, uuidPattern } from "../../../../lib/supabase/server";
import { messages } from "../../../../messages/en";
import { ActionForm } from "../../../_components/action-form";
import { removeMember, removeOffer, removeProject } from "../actions";
import { AboutForm, AddMemberForm, AddOfferForm, AddProjectForm, LogoForm } from "./forms";

const m = messages.company;

type Company = { id: string; name: string; logo_path: string | null; about: string | null; follower_count: number };
type Project = { id: string; name: string; locality: string | null };
type Offer = { id: string; kind: keyof typeof m.offerKinds; title: string; starts_on: string; ends_on: string };
// Counts come from company_offer_counts(): only the company's staff may read them.
type OfferCounts = { offer_id: string; view_count: number; opt_in_count: number };
type Member = { user_id: string; role: keyof typeof m.roles; profile: { full_name: string } };

/** A company's own page editor: logo, about, projects, and (for owners) its staff. */
export default async function CompanyPage({ params }: PageProps<"/company/[companyId]">) {
  const { companyId } = await params;
  const { supabase, userId } = await signedInClient("/company/login");
  if (!uuidPattern.test(companyId)) return <Text>{m.notMember}</Text>;
  // The member list is visible only to the company's own staff, so an empty one means "not your company".
  const [company, projects, members, offers, offerCounts] = await Promise.all([
    supabase.from("companies").select("id, name, logo_path, about, follower_count").eq("id", companyId).maybeSingle<Company>(),
    // ponytail: the newest 100 projects; page them when a company has more.
    supabase
      .from("company_projects")
      .select("id, name, locality")
      .eq("company_id", companyId)
      .order("created_at", { ascending: false })
      .limit(100)
      .overrideTypes<Project[], { merge: false }>(),
    supabase
      .from("company_members")
      .select("user_id, role, profile:profiles!company_members_user_id_fkey!inner(full_name)")
      .eq("company_id", companyId)
      .order("created_at")
      .limit(100)
      .overrideTypes<Member[], { merge: false }>(),
    // ponytail: the latest 100 offers; page them when a company posts more.
    supabase
      .from("company_offers")
      .select("id, kind, title, starts_on, ends_on")
      .eq("company_id", companyId)
      .order("starts_on", { ascending: false })
      .limit(100)
      .overrideTypes<Offer[], { merge: false }>(),
    supabase.rpc("company_offer_counts", { company: companyId }),
  ]);
  for (const result of [company, projects, members, offers]) if (result.error) throw result.error;
  const myRole = members.data?.find((member) => member.user_id === userId)?.role;
  if (!company.data || !myRole) return <Text>{m.notMember}</Text>;
  // Checked only now: for someone not on the staff the counts call is refused, and they were turned away above.
  if (offerCounts.error) throw offerCounts.error;
  const countsByOffer = new Map((offerCounts.data as OfferCounts[]).map((counts) => [counts.offer_id, counts]));
  const logoUrl = company.data.logo_path
    ? publicFileUrl("company-logos", company.data.logo_path)
    : undefined;
  return (
    <VStack gap={6}>
      <HStack gap={4}>
        <Avatar src={logoUrl} name={company.data.name} size={64} tooltip={false} />
        <VStack gap={1}>
          <Heading level={1}>{company.data.name}</Heading>
          <Text color="secondary">
            {company.data.follower_count} {m.followers}
          </Text>
        </VStack>
      </HStack>
      <HStack gap={2} wrap="wrap">
        <Button href={`/company/${companyId}/recruit`} variant="primary" label={m.recruit} />
        <Button href={`/company/${companyId}/requests`} label={m.requestsSent} />
        <Button href={`/company/${companyId}/ads`} label={m.ads} />
      </HStack>

      <VStack gap={3}>
        <Heading level={2}>{m.pageSection}</Heading>
        <LogoForm companyId={companyId} />
        <AboutForm companyId={companyId} about={company.data.about ?? ""} />
      </VStack>

      <VStack gap={3}>
        <Heading level={2}>{m.projects}</Heading>
        <AddProjectForm companyId={companyId} />
        {projects.data?.length === 0 ? <Text>{m.projectsEmpty}</Text> : null}
        <List hasDividers>
          {projects.data?.map((project) => (
            <ListItem
              key={project.id}
              label={project.name}
              description={project.locality ?? undefined}
              endContent={
                <ActionForm action={removeProject.bind(null, project.id)}>
                  <Button type="submit" variant="ghost" label={m.removeProject} />
                </ActionForm>
              }
            />
          ))}
        </List>
      </VStack>

      <VStack gap={3}>
        <Heading level={2}>{m.offers}</Heading>
        <AddOfferForm companyId={companyId} />
        {offers.data?.length === 0 ? <Text>{m.offersEmpty}</Text> : null}
        <List hasDividers>
          {offers.data?.map((offer) => (
            <ListItem
              key={offer.id}
              label={`${m.offerKinds[offer.kind]}: ${offer.title}`}
              description={`${offer.starts_on} – ${offer.ends_on} · ${countsByOffer.get(offer.id)?.view_count ?? 0} / ${countsByOffer.get(offer.id)?.opt_in_count ?? 0} ${m.offerCounts}`}
              endContent={
                <ActionForm action={removeOffer.bind(null, offer.id)}>
                  <Button type="submit" variant="ghost" label={m.removeOffer} />
                </ActionForm>
              }
            />
          ))}
        </List>
      </VStack>

      <VStack gap={3}>
        <Heading level={2}>{m.staff}</Heading>
        {myRole === "owner" ? <AddMemberForm companyId={companyId} /> : null}
        <List hasDividers>
          {members.data?.map((member) => (
            <ListItem
              key={member.user_id}
              label={member.profile.full_name}
              description={m.roles[member.role]}
              endContent={
                myRole === "owner" ? (
                  <ActionForm action={removeMember.bind(null, companyId, member.user_id)}>
                    <Button type="submit" variant="ghost" label={m.removeMember} />
                  </ActionForm>
                ) : null
              }
            />
          ))}
        </List>
      </VStack>
    </VStack>
  );
}
