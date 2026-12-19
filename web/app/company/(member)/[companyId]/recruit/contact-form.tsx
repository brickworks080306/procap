"use client";

import { useState } from "react";
import { TextInput } from "@astryxdesign/core/TextInput";
import { messages } from "../../../../../messages/en";
import { ActionForm } from "../../../../_components/action-form";
import { sendContactRequest } from "../../actions";
import { SubmitButton } from "../../../../_components/submit-button";

const m = messages.company;

/** Sends this person a contact request carrying the company's offer; it arrives in their Chat. */
export function ContactForm({ companyId, personId }: { companyId: string; personId: string }) {
  const [message, setMessage] = useState("");
  return (
    <ActionForm action={sendContactRequest.bind(null, companyId, personId)}>
      <TextInput label={m.contactOfferLabel} htmlName="message" value={message} onChange={setMessage} />
      <SubmitButton label={m.contact} />
    </ActionForm>
  );
}
