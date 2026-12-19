import { Avatar } from "@astryxdesign/core/Avatar";
import { Card } from "@astryxdesign/core/Card";
import { Heading } from "@astryxdesign/core/Heading";
import { List, ListItem } from "@astryxdesign/core/List";
import { Token } from "@astryxdesign/core/Token";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../../messages/en";
import { ActionForm } from "../../../../_components/action-form";
import { removeMember } from "../../actions";
import { companyAccess } from "../../company-access";
import { AddMemberForm } from "../forms";
import { SubmitButton } from "../../../../_components/submit-button";

const m = messages.company;

type Member = { user_id: string; role: keyof typeof m.roles; profile: { full_name: string } };

/** Who runs the company on ProCap. Only owners add or remove people. */
export default async function CompanyTeamPage({ params }: PageProps<"/company/[companyId]/team">) {
  const { companyId } = await params;
  const access = await companyAccess(companyId);
  if (!access) return null; // The layout already says why.
  const members = await access.supabase
    .from("company_members")
    .select("user_id, role, profile:profiles!company_members_user_id_fkey!inner(full_name)")
    .eq("company_id", companyId)
    .order("created_at")
    .limit(100)
    .overrideTypes<Member[], { merge: false }>();
  if (members.error) throw members.error;
  const isOwner = access.role === "owner";
  return (
    <VStack gap={6}>
      <Heading level={1}>{m.staff}</Heading>
      {isOwner ? (
        <Card elevation="low" padding={5}>
          <AddMemberForm companyId={companyId} />
        </Card>
      ) : null}
      <Card elevation="low" padding={5}>
        <List hasDividers>
          {members.data.map((member) => (
            <ListItem
              key={member.user_id}
              startContent={<Avatar name={member.profile.full_name} size={40} tooltip={false} />}
              label={member.profile.full_name}
              description={<Token label={m.roles[member.role]} color={member.role === "owner" ? "purple" : "blue"} size="sm" />}
              endContent={
                isOwner ? (
                  <ActionForm action={removeMember.bind(null, companyId, member.user_id)}>
                    <SubmitButton variant="ghost" label={m.removeMember} />
                  </ActionForm>
                ) : null
              }
            />
          ))}
        </List>
      </Card>
    </VStack>
  );
}
