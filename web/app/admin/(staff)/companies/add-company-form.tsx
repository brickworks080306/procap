"use client";

import { useState } from "react";
import { Selector } from "@astryxdesign/core/Selector";
import { TextInput } from "@astryxdesign/core/TextInput";
import { messages } from "../../../../messages/en";
import { ActionForm } from "../../../_components/action-form";
import { createCompany } from "../actions";
import { SubmitButton } from "../../../_components/submit-button";

const m = messages.admin;
const cityOptions = [
  ...Object.entries(messages.cities).map(([value, label]) => ({ value, label })),
  { value: "other", label: m.otherCity },
];

/** Creates a company with its first owner, found by the code in their profile share link. */
export function AddCompanyForm() {
  const [name, setName] = useState("");
  const [city, setCity] = useState("jaipur");
  const [ownerCode, setOwnerCode] = useState("");
  return (
    <ActionForm action={createCompany}>
      <TextInput label={m.companyNameLabel} htmlName="name" value={name} onChange={setName} />
      <Selector label={m.companyCityLabel} htmlName="city" options={cityOptions} value={city} onChange={setCity} />
      <TextInput label={m.ownerCodeLabel} htmlName="ownerCode" value={ownerCode} onChange={setOwnerCode} />
      <SubmitButton variant="primary" label={m.addCompany} />
    </ActionForm>
  );
}
