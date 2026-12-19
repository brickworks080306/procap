import { Heading } from "@astryxdesign/core/Heading";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { cityName, messages } from "../../../../messages/en";
import { staffSession } from "../staff-access";
import { AddCompanyForm } from "./add-company-form";

const m = messages.admin;

type Company = { id: string; name: string; city: string; follower_count: number };

/** Companies on ProCap, newest first, and the form to add one; each opens its pages here. Admins only. */
export default async function CompaniesPage() {
  const { supabase, role } = await staffSession();
  if (role !== "admin") return <Text>{m.notAllowed}</Text>;
  // ponytail: the newest 100; add paging when there are more companies than that.
  const { data, error } = await supabase
    .from("companies")
    .select("id, name, city, follower_count")
    .order("created_at", { ascending: false })
    .limit(100)
    .overrideTypes<Company[], { merge: false }>();
  if (error) throw error;
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.companies}</Heading>
      <Text color="secondary">{m.companiesHint}</Text>
      <AddCompanyForm />
      {data.length === 0 ? <Text>{m.companiesEmpty}</Text> : null}
      <List hasDividers>
        {data.map((company) => (
          <ListItem
            key={company.id}
            label={company.name}
            description={`${cityName(company.city) ?? m.otherCity} · ${company.follower_count} ${m.followers}`}
            href={`/admin/companies/${company.id}`}
          />
        ))}
      </List>
    </VStack>
  );
}
