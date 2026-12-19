"use client";

import Form from "next/form";
import { useState } from "react";
import { HStack } from "@astryxdesign/core/HStack";
import { Selector } from "@astryxdesign/core/Selector";
import { TextInput } from "@astryxdesign/core/TextInput";
import { messages } from "../../../../../messages/en";
import { SubmitButton } from "../../../../_components/submit-button";

const m = messages.company;
const cityOptions = [
  ...Object.entries(messages.cities).map(([value, label]) => ({ value, label })),
  { value: "other", label: messages.admin.otherCity },
];

/** The search filters, sent in the address (a GET form), so a search can be paged and shared within the team. */
export function RecruitFilters({ action, city, experience }: { action: string; city: string; experience: string }) {
  const [chosenCity, setChosenCity] = useState(city);
  const [minimumExperience, setMinimumExperience] = useState(experience);
  return (
    <Form action={action}>
      <HStack gap={2} wrap="wrap" vAlign="end">
        <Selector label={m.recruitCityLabel} htmlName="city" options={cityOptions} value={chosenCity} onChange={setChosenCity} />
        <TextInput
          label={m.recruitExperienceLabel}
          htmlName="experience"
          inputMode="numeric"
          value={minimumExperience}
          onChange={setMinimumExperience}
        />
        <SubmitButton variant="primary" label={m.search} />
      </HStack>
    </Form>
  );
}
