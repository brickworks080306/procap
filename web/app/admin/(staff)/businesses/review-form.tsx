"use client";

import { useState } from "react";
import { Button } from "@astryxdesign/core/Button";
import { HStack } from "@astryxdesign/core/HStack";
import { TextInput } from "@astryxdesign/core/TextInput";
import { messages } from "../../../../messages/en";
import { ActionForm } from "../../../_components/action-form";
import { reviewBusiness } from "../actions";

const m = messages.admin;

/** Approve, or reject with a reason the person will see. */
export function BusinessReviewForm({ applicationId }: { applicationId: number }) {
  const [reason, setReason] = useState("");
  return (
    <ActionForm action={reviewBusiness.bind(null, applicationId)}>
      <TextInput label={m.rejectReasonLabel} htmlName="reason" value={reason} onChange={setReason} />
      <HStack gap={2}>
        <Button type="submit" name="decision" value="approve" variant="primary" label={m.approve} />
        <Button type="submit" name="decision" value="reject" variant="destructive" label={m.reject} />
      </HStack>
    </ActionForm>
  );
}
