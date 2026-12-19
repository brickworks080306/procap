"use client";

import { useState, useTransition } from "react";
import { Banner } from "@astryxdesign/core/Banner";
import { Button } from "@astryxdesign/core/Button";
import type { ISODateString } from "@astryxdesign/core/Calendar";
import { CheckboxInput } from "@astryxdesign/core/CheckboxInput";
import { DateInput } from "@astryxdesign/core/DateInput";
import { HStack } from "@astryxdesign/core/HStack";
import { Selector } from "@astryxdesign/core/Selector";
import { TextInput } from "@astryxdesign/core/TextInput";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import type { ActionState } from "../../../_components/action-form";
import { requestExport } from "./actions";
import {
  datasetsWithContacts,
  exportDatasets,
  type ExportDataset,
} from "./datasets";

const m = messages.admin;

/** Pick a dataset and dates (last 30 days to start); phones and emails only with a reason. */
export function ExportForm({
  today,
  monthAgo,
  yearAgo,
}: {
  today: ISODateString;
  monthAgo: ISODateString;
  yearAgo: ISODateString;
}) {
  const [dataset, setDataset] = useState<ExportDataset>("people");
  const [from, setFrom] = useState<ISODateString | undefined>(monthAgo);
  const [to, setTo] = useState<ISODateString | undefined>(today);
  const [includeContacts, setIncludeContacts] = useState(false);
  const [reason, setReason] = useState("");
  const [result, setResult] = useState<ActionState | null>(null);
  const [isPending, startTransition] = useTransition();
  const contactsAllowed = datasetsWithContacts.includes(dataset);

  function start() {
    startTransition(async () => {
      setResult(
        await requestExport({
          dataset,
          from: from ?? "",
          to: to ?? "",
          includeContacts: contactsAllowed && includeContacts,
          reason,
        }),
      );
    });
  }

  return (
    <VStack gap={3}>
      <Selector
        label={m.exportDatasetLabel}
        options={exportDatasets.map((value) => ({
          value,
          label: m.exportDatasets[value],
        }))}
        value={dataset}
        onChange={(value) => setDataset(value as ExportDataset)}
      />
      <HStack gap={3} wrap="wrap">
        <DateInput
          label={m.exportFrom}
          value={from}
          onChange={setFrom}
          min={yearAgo}
          max={today}
        />
        <DateInput
          label={m.exportTo}
          value={to}
          onChange={setTo}
          min={yearAgo}
          max={today}
        />
      </HStack>
      {contactsAllowed ? (
        <CheckboxInput
          label={m.exportContacts}
          description={m.exportContactsHint}
          value={includeContacts}
          onChange={setIncludeContacts}
        />
      ) : null}
      {contactsAllowed && includeContacts ? (
        <TextInput
          label={m.exportReasonLabel}
          value={reason}
          onChange={setReason}
        />
      ) : null}
      <HStack gap={2}>
        <Button label={m.exportStart} onClick={start} isLoading={isPending} />
      </HStack>
      {result?.error ? <Banner status="error" title={result.error} /> : null}
      {result?.done ? <Banner status="success" title={result.done} /> : null}
    </VStack>
  );
}
