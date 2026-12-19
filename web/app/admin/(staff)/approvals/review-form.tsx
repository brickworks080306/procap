"use client";

import { useState } from "react";
import { HStack } from "@astryxdesign/core/HStack";
import { TextInput } from "@astryxdesign/core/TextInput";
import { messages } from "../../../../messages/en";
import { ActionForm } from "../../../_components/action-form";
import { reviewBoost } from "../actions";
import { SubmitButton } from "../../../_components/submit-button";

const m = messages.admin;

/** Approve the boost so it runs, or reject it with a note the company sees. */
export function BoostReviewForm({ boostId }: { boostId: string }) {
  const [note, setNote] = useState("");
  return (
    <ActionForm action={reviewBoost.bind(null, boostId)}>
      <TextInput label={m.rejectNoteLabel} htmlName="note" value={note} onChange={setNote} />
      <HStack gap={2}>
        <SubmitButton name="decision" value="approve" variant="primary" label={m.approve} />
        <SubmitButton name="decision" value="reject" variant="destructive" label={m.reject} />
      </HStack>
    </ActionForm>
  );
}
