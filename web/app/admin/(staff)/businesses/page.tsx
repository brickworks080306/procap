import { Heading } from "@astryxdesign/core/Heading";
import { Link } from "@astryxdesign/core/Link";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { staffSession } from "../staff-access";
import { BusinessReviewForm } from "./review-form";

const m = messages.admin;

type BusinessApplication = {
  application_id: number;
  applicant_name: string;
  legal_name: string;
  city: string;
  gst_number: string;
  rera_number: string;
  rera_document_path: string;
  registered_address: string;
  operating_address: string | null;
  owner_name: string;
  owner_phone: string;
  email: string;
};

/** Companies asking to be verified, oldest first: their details, the RERA registration, and the decision. */
export default async function BusinessesPage() {
  const { supabase } = await staffSession();
  const { data, error } = await supabase.rpc("business_queue");
  if (error?.code === "42501") return <Text>{m.notAllowed}</Text>;
  if (error) throw error;
  const applications = data as BusinessApplication[];
  // Links last five minutes and are signed as the verifier, so the storage rules check their role too.
  const { data: links, error: linkError } =
    applications.length === 0
      ? { data: [], error: null }
      : await supabase.storage.from("business-documents").createSignedUrls(
          applications.map((application) => application.rera_document_path),
          300,
        );
  if (linkError) throw linkError;
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.businesses}</Heading>
      <Text color="secondary">{m.businessesHint}</Text>
      {applications.length === 0 ? <Text>{m.businessesEmpty}</Text> : null}
      <List hasDividers>
        {applications.map((application, index) => {
          const documentUrl = links[index]?.signedUrl;
          return (
            <ListItem
              key={application.application_id}
              align="start"
              label={application.legal_name}
              description={
                <VStack gap={2}>
                  <Text>
                    {m.business.city}: {application.city} · {m.business.gst}: {application.gst_number} · {m.reraNumber}:{" "}
                    {application.rera_number}
                  </Text>
                  <Text>
                    {m.business.registeredAddress}: {application.registered_address}
                  </Text>
                  {application.operating_address ? (
                    <Text>
                      {m.business.operatingAddress}: {application.operating_address}
                    </Text>
                  ) : null}
                  <Text>
                    {m.business.owner}: {application.owner_name} · {application.owner_phone} · {application.email}
                  </Text>
                  <Text color="secondary">
                    {m.business.sentBy}: {application.applicant_name}
                  </Text>
                  {documentUrl ? (
                    <Link href={documentUrl} isExternalLink>
                      {m.business.openRera}
                    </Link>
                  ) : null}
                  <BusinessReviewForm applicationId={application.application_id} />
                </VStack>
              }
            />
          );
        })}
      </List>
    </VStack>
  );
}
