import { Avatar } from "@astryxdesign/core/Avatar";
import { Card } from "@astryxdesign/core/Card";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../../messages/en";
import { ActionForm } from "../../../../_components/action-form";
import { SubmitButton } from "../../../../_components/submit-button";
import { approveAssociate, removeAssociate } from "../../actions";
import { companyAccess } from "../../company-access";
import { InviteAssociateForm } from "../forms";

const m = messages.company;

type Status = "applied" | "invited" | "active";
type Associate = { user_id: string; status: Status; profile: { full_name: string } };

const sections: { status: Status; title: string }[] = [
  { status: "applied", title: m.associatesApplied },
  { status: "active", title: m.associatesActive },
  { status: "invited", title: m.associatesInvited },
];

/** The company's hired associates: only they may opt in to its offers and targets. */
export default async function CompanyAssociatesPage({ params }: PageProps<"/company/[companyId]/associates">) {
  const { companyId } = await params;
  const access = await companyAccess(companyId);
  if (!access) return null; // The layout already says why.
  const associates = await access.supabase
    .from("company_associates")
    .select("user_id, status, profile:profiles!company_associates_user_id_fkey!inner(full_name)")
    .eq("company_id", companyId)
    .neq("status", "ended")
    .order("created_at", { ascending: false })
    // ponytail: the latest 200; page them when a company has more.
    .limit(200)
    .overrideTypes<Associate[], { merge: false }>();
  if (associates.error) throw associates.error;
  return (
    <VStack gap={6}>
      <VStack gap={2}>
        <Heading level={1}>{m.pages.associates}</Heading>
        <Text color="secondary">{m.associatesHint}</Text>
      </VStack>
      <Card elevation="low" padding={5}>
        <InviteAssociateForm companyId={companyId} />
      </Card>
      {associates.data.length === 0 ? <Text color="secondary">{m.associatesEmpty}</Text> : null}
      {sections.map(({ status, title }) => {
        const people = associates.data.filter((associate) => associate.status === status);
        if (people.length === 0) return null;
        return (
          <Card key={status} elevation="low" padding={5}>
            <VStack gap={3}>
              <Heading level={2}>{`${title} (${people.length})`}</Heading>
              <List hasDividers>
                {people.map((person) => (
                  <ListItem
                    key={person.user_id}
                    startContent={<Avatar name={person.profile.full_name} size={40} tooltip={false} />}
                    label={person.profile.full_name}
                    description={
                      <HStack gap={2}>
                        {status === "applied" ? (
                          <ActionForm action={approveAssociate.bind(null, companyId, person.user_id)}>
                            <SubmitButton label={m.approveAssociate} />
                          </ActionForm>
                        ) : null}
                        <ActionForm action={removeAssociate.bind(null, companyId, person.user_id)}>
                          <SubmitButton
                            variant="ghost"
                            label={
                              status === "applied"
                                ? m.declineAssociate
                                : status === "invited"
                                  ? m.cancelInvite
                                  : m.removeAssociate
                            }
                          />
                        </ActionForm>
                      </HStack>
                    }
                  />
                ))}
              </List>
            </VStack>
          </Card>
        );
      })}
    </VStack>
  );
}
