import { Avatar } from "@astryxdesign/core/Avatar";
import { Card } from "@astryxdesign/core/Card";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { publicFileUrl } from "../../../../../lib/supabase/server";
import { messages } from "../../../../../messages/en";
import { ActionForm } from "../../../../_components/action-form";
import { removeProject } from "../../actions";
import { companyAccess } from "../../company-access";
import { AboutForm, AddProjectForm, LogoForm } from "../forms";
import { SubmitButton } from "../../../../_components/submit-button";

const m = messages.company;

type Project = { id: string; name: string; locality: string | null };

/** What associates see on the company's page: its logo, about text and projects. */
export default async function CompanyProfilePage({ params }: PageProps<"/company/[companyId]/profile">) {
  const { companyId } = await params;
  const access = await companyAccess(companyId);
  if (!access) return null; // The layout already says why.
  // ponytail: the newest 100 projects; page them when a company has more.
  const projects = await access.supabase
    .from("company_projects")
    .select("id, name, locality")
    .eq("company_id", companyId)
    .order("created_at", { ascending: false })
    .limit(100)
    .overrideTypes<Project[], { merge: false }>();
  if (projects.error) throw projects.error;
  const logoPath = access.company.logo_path;
  const logoUrl = logoPath ? publicFileUrl("company-logos", logoPath) : undefined;
  return (
    <VStack gap={6}>
      <HStack gap={4} vAlign="center">
        <Avatar src={logoUrl} name={access.company.name} size={64} tooltip={false} />
        <Heading level={1}>{access.company.name}</Heading>
      </HStack>
      <Card elevation="low" padding={5}>
        <VStack gap={4}>
          <Heading level={2}>{m.pageSection}</Heading>
          <LogoForm companyId={companyId} />
          <AboutForm companyId={companyId} about={access.company.about ?? ""} />
        </VStack>
      </Card>
      <Card elevation="low" padding={5}>
        <VStack gap={4}>
          <Heading level={2}>{m.projects}</Heading>
          <AddProjectForm companyId={companyId} />
          {projects.data.length === 0 ? <Text color="secondary">{m.projectsEmpty}</Text> : null}
          <List hasDividers>
            {projects.data.map((project) => (
              <ListItem
                key={project.id}
                label={project.name}
                description={project.locality ?? undefined}
                endContent={
                  <ActionForm action={removeProject.bind(null, project.id)}>
                    <SubmitButton variant="ghost" label={m.removeProject} />
                  </ActionForm>
                }
              />
            ))}
          </List>
        </VStack>
      </Card>
    </VStack>
  );
}
