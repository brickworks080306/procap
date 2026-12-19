"use client";

import { useState, useTransition } from "react";
import { Banner } from "@astryxdesign/core/Banner";
import { Button } from "@astryxdesign/core/Button";
import { CheckboxList, CheckboxListItem } from "@astryxdesign/core/CheckboxList";
import { HStack } from "@astryxdesign/core/HStack";
import { Selector } from "@astryxdesign/core/Selector";
import { Tab, TabList } from "@astryxdesign/core/TabList";
import { Text } from "@astryxdesign/core/Text";
import { TextInput } from "@astryxdesign/core/TextInput";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { setVisibilityLevel, undoVisibilityLevels } from "./actions";
import { visibilityKinds, type LevelChange, type VisibilityKind } from "./kinds";
import { SubmitButton } from "../../../_components/submit-button";

const m = messages.admin;

/** People, Companies, Teams, Groups: each tab is a link, so the page shows that kind. */
export function KindTabs({ kind }: { kind: VisibilityKind }) {
  return (
    <TabList value={kind} onChange={() => {}} hasDivider>
      {visibilityKinds.map((each) => (
        <Tab key={each} value={each} label={m.visibilityKinds[each]} href={`/admin/visibility?kind=${each}`} />
      ))}
    </TabList>
  );
}

/** Finds profiles of one kind by name or profile code; the page reads the query from the address. */
export function SearchForm({ kind, query }: { kind: VisibilityKind; query: string }) {
  const [text, setText] = useState(query);
  return (
    <form action="/admin/visibility" method="get">
      <input type="hidden" name="kind" value={kind} />
      <HStack gap={2} vAlign="end" wrap="wrap">
        <TextInput
          label={kind === "team" ? m.visibilitySearchTeamLabel : m.visibilitySearchLabel}
          htmlName="q"
          value={text}
          onChange={setText}
        />
        <SubmitButton label={m.search} />
      </HStack>
    </form>
  );
}

export type Found = { subject_id: string; name: string; detail: string | null; level: number };

/** Tick one or more of the search results, pick a level, give a reason, save; then undo if it was a mistake. */
export function LevelEditor({ kind, found }: { kind: VisibilityKind; found: Found[] }) {
  const [ticked, setTicked] = useState<string[]>([]);
  const [level, setLevel] = useState("4");
  const [reason, setReason] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [saved, setSaved] = useState<LevelChange[] | null>(null);
  const [undone, setUndone] = useState(false);
  const [isPending, startTransition] = useTransition();

  if (found.length === 0) return <Text>{m.visibilityNoResults}</Text>;

  function save() {
    startTransition(async () => {
      const result = await setVisibilityLevel(kind, ticked, Number(level), reason);
      setUndone(false);
      if ("error" in result) {
        setError(result.error);
        setSaved(null);
        return;
      }
      setError(null);
      setSaved(result.changes);
    });
  }

  function undo() {
    if (!saved) return;
    startTransition(async () => {
      const result = await undoVisibilityLevels(kind, saved);
      if ("error" in result) {
        setError(result.error);
        return;
      }
      setSaved(null);
      setUndone(true);
    });
  }

  return (
    <VStack gap={3}>
      <CheckboxList label={m.visibilityPick} value={ticked} onChange={setTicked} hasDividers>
        {found.map((profile) => (
          <CheckboxListItem
            key={profile.subject_id}
            value={profile.subject_id}
            label={profile.name}
            description={profile.detail ?? undefined}
            endContent={<Text color="secondary">{`${m.levelNow} ${profile.level}`}</Text>}
          />
        ))}
      </CheckboxList>
      <Selector
        label={m.levelLabel}
        options={(["5", "4", "3", "2", "1"] as const).map((value) => ({ value, label: m.levels[value] }))}
        value={level}
        onChange={setLevel}
      />
      <TextInput label={m.visibilityReasonLabel} value={reason} onChange={setReason} />
      <HStack gap={2}>
        <Button label={m.save} onClick={save} isLoading={isPending} />
      </HStack>
      {error ? <Banner status="error" title={error} /> : null}
      {saved ? (
        <Banner
          status="success"
          title={saved.length === 0 ? m.nothingChanged : `${m.savedFor} ${saved.length}.`}
          endContent={saved.length > 0 ? <Button variant="ghost" label={m.undo} onClick={undo} isLoading={isPending} /> : null}
        />
      ) : null}
      {undone ? <Banner status="success" title={m.undone} /> : null}
    </VStack>
  );
}
