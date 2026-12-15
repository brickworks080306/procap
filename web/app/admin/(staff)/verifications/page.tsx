import { Heading } from "@astryxdesign/core/Heading";
import { Link } from "@astryxdesign/core/Link";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { staffSession } from "../staff-access";
import { ReviewForm } from "./review-form";

const m = messages.admin;

type VerificationRequest = {
  request_id: number;
  full_name: string;
  rera_number: string;
  certificate_path: string;
};

/** RERA checks waiting, oldest first: the number, the certificate, and the decision. */
export default async function VerificationsPage() {
  const { supabase } = await staffSession();
  const { data, error } = await supabase.rpc("verification_queue");
  if (error?.code === "42501") return <Text>{m.notAllowed}</Text>;
  if (error) throw error;
  const requests = data as VerificationRequest[];
  // Links last five minutes and are signed as the verifier, so the storage rules check their role too.
  const { data: links, error: linkError } =
    requests.length === 0
      ? { data: [], error: null }
      : await supabase.storage.from("rera-certificates").createSignedUrls(
          requests.map((request) => request.certificate_path),
          300,
        );
  if (linkError) throw linkError;
  return (
    <VStack gap={4}>
      <Heading level={1}>{m.verifications}</Heading>
      <Text color="secondary">{m.verificationsHint}</Text>
      {requests.length === 0 ? <Text>{m.verificationsEmpty}</Text> : null}
      <List hasDividers>
        {requests.map((request, index) => {
          const certificateUrl = links[index]?.signedUrl;
          return (
            <ListItem
              key={request.request_id}
              align="start"
              label={request.full_name}
              description={
                <VStack gap={2}>
                  <Text>
                    {m.reraNumber}: {request.rera_number}
                  </Text>
                  {certificateUrl ? (
                    <Link href={certificateUrl} isExternalLink>
                      {m.openCertificate}
                    </Link>
                  ) : null}
                  <ReviewForm requestId={request.request_id} />
                </VStack>
              }
            />
          );
        })}
      </List>
    </VStack>
  );
}
