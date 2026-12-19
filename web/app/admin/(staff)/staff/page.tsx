import { Heading } from "@astryxdesign/core/Heading";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { ActionForm } from "../../../_components/action-form";
import { removeStaff } from "../actions";
import { staffSession, type StaffRole } from "../staff-access";
import { AddStaffForm } from "./add-staff-form";
import { SubmitButton } from "../../../_components/submit-button";

const m = messages.admin;

type StaffMember = { user_id: string; role: StaffRole; profiles: { full_name: string } | null };

/** Who is on the staff, with their role. Admins only. */
export default async function StaffPage() {
  const { supabase, role } = await staffSession();
  if (role !== "admin") return <Text>{m.notAllowed}</Text>;
  // ponytail: one page of 200; the staff list stays far smaller than that.
  const { data, error } = await supabase
    .from("staff_members")
    .select("user_id, role, profiles!staff_members_user_id_fkey(full_name)")
    .order("created_at")
    .limit(200)
    .overrideTypes<StaffMember[], { merge: false }>();
  if (error) throw error;
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.staff}</Heading>
      <Text color="secondary">{m.staffHint}</Text>
      <AddStaffForm />
      {data.length === 0 ? <Text>{m.staffEmpty}</Text> : null}
      <List hasDividers>
        {data.map((member) => (
          <ListItem
            key={member.user_id}
            label={member.profiles?.full_name ?? ""}
            description={m.roles[member.role]}
            endContent={
              <ActionForm action={removeStaff.bind(null, member.user_id)}>
                <SubmitButton variant="ghost" label={m.removeStaff} />
              </ActionForm>
            }
          />
        ))}
      </List>
    </VStack>
  );
}
