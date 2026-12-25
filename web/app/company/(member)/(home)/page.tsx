import { redirect } from "next/navigation";
import { Heading } from "@astryxdesign/core/Heading";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { signedInClient } from "../../../../lib/supabase/server";
import { messages } from "../../../../messages/en";

const m = messages.company;

type Membership = { role: keyof typeof m.roles; company: { id: string; name: string } };

/** The companies the signed-in person runs; with just one, it opens at once. */
export default async function CompanyHome() {
  const { supabase, userId } = await signedInClient("/company/login");
  // A person runs a handful of companies at most.
  const { data, error } = await supabase
    .from("company_members")
    .select("role, company:companies!inner(id, name)")
    .eq("user_id", userId)
    .limit(50)
    .overrideTypes<Membership[], { merge: false }>();
  if (error) throw error;
  if (data.length === 0) {
    // ProCap admins run no company themselves; they manage every company from the admin panel.
    const { data: staffRole } = await supabase.rpc("my_staff_role");
    if (staffRole === "admin") redirect("/admin/companies");
    return <Text>{m.notMember}</Text>;
  }
  if (data.length === 1) redirect(`/company/${data[0].company.id}`);
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.chooseCompany}</Heading>
      <List hasDividers>
        {data.map(({ role, company }) => (
          <ListItem key={company.id} label={company.name} description={m.roles[role]} href={`/company/${company.id}`} />
        ))}
      </List>
    </VStack>
  );
}
