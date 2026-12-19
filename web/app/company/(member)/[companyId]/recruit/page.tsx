import { Button } from "@astryxdesign/core/Button";
import type { CompanyPageProps } from "../../company-pages";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { Token } from "@astryxdesign/core/Token";
import { VStack } from "@astryxdesign/core/VStack";
import { signedInClient, uuidPattern } from "../../../../../lib/supabase/server";
import { cityName, messages } from "../../../../../messages/en";
import { ContactForm } from "./contact-form";
import { RecruitFilters } from "./filters";

const m = messages.company;

type Associate = {
  person_id: string;
  full_name: string;
  city: string;
  company_name: string | null;
  experience_years: number | null;
  skills: string[];
  verified: boolean;
};

function single(value: string | string[] | undefined) {
  return typeof value === "string" ? value : "";
}

/** Search associates who let companies find them, by city and experience, 20 at a time. */
export default async function RecruitPage({ params, searchParams, base }: CompanyPageProps<PageProps<"/company/[companyId]/recruit">>) {
  const { companyId } = await params;
  const home = base ?? `/company/${companyId}`;
  const query = await searchParams;
  const { supabase } = await signedInClient("/company/login");
  if (!uuidPattern.test(companyId)) return <Text>{m.notMember}</Text>;
  const city = single(query.city) || "jaipur";
  const experience = single(query.experience).replace(/\D/g, "").slice(0, 2);
  const afterName = single(query.afterName);
  const afterId = single(query.afterId);
  const { data, error } = await supabase.rpc("search_associates", {
    company: companyId,
    search_city: city,
    min_experience: experience === "" ? null : Number(experience),
    after_name: afterName === "" || !uuidPattern.test(afterId) ? null : afterName,
    after_id: uuidPattern.test(afterId) ? afterId : null,
  });
  if (error?.code === "42501") return <Text>{m.notMember}</Text>;
  if (error) throw error;
  const associates = data as Associate[];
  const last = associates.at(-1);
  const next =
    associates.length === 20 && last
      ? `${home}/recruit?${new URLSearchParams({ city, experience, afterName: last.full_name, afterId: last.person_id })}`
      : null;
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.recruit}</Heading>
      <Text color="secondary">{m.recruitHint}</Text>
      <RecruitFilters action={`${home}/recruit`} city={city} experience={experience} />
      {associates.length === 0 ? <Text>{m.noAssociates}</Text> : null}
      <List hasDividers>
        {associates.map((person) => (
          <ListItem
            key={person.person_id}
            align="start"
            label={person.full_name}
            description={
              <VStack gap={1}>
                <Text color="secondary">
                  {[
                    cityName(person.city) ?? messages.admin.otherCity,
                    person.company_name,
                    person.experience_years === null ? null : `${person.experience_years} ${m.yearsExperience}`,
                  ]
                    .filter(Boolean)
                    .join(" · ")}
                </Text>
                {person.skills.length > 0 ? (
                  <HStack gap={1} wrap="wrap">
                    {person.skills.map((skill) => (
                      <Token key={skill} label={skill} />
                    ))}
                  </HStack>
                ) : null}
                <ContactForm companyId={companyId} personId={person.person_id} />
              </VStack>
            }
            endContent={person.verified ? <Token label={m.verified} color="green" /> : null}
          />
        ))}
      </List>
      {next ? <Button href={next} label={m.moreAssociates} /> : null}
    </VStack>
  );
}
