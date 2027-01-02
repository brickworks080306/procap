import { Button } from "@astryxdesign/core/Button";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { uuidPattern } from "../../../../lib/supabase/server";
import { messages } from "../../../../messages/en";
import { ActionForm } from "../../../_components/action-form";
import { staffSession } from "../staff-access";
import { resetVisibilityLevel } from "./actions";
import { KindTabs, LevelEditor, SearchForm, type Found } from "./controls";
import { isVisibilityKind, type VisibilityKind } from "./kinds";
import { SubmitButton } from "../../../_components/submit-button";

const m = messages.admin;
const pageSize = 25;

type Levelled = { subject_id: string; name: string | null; level: number; set_at: string; set_by_name: string | null };
type Change = { id: number; old_level: number; new_level: number; reason: string; changed_by_name: string | null; changed_at: string };

/** Raise or lower how widely people's, companies', teams' and groups' posts are shown. Admins and moderators. */
export default async function VisibilityPage({ searchParams }: PageProps<"/admin/visibility">) {
  const { supabase, role } = await staffSession();
  if (role !== "admin" && role !== "moderator") return <Text>{m.notAllowed}</Text>;
  const params = await searchParams;
  const kind: VisibilityKind = isVisibilityKind(params.kind) ? params.kind : "person";
  const query = typeof params.q === "string" ? params.q.trim().slice(0, 60) : "";
  const [afterSetAt, afterId] = typeof params.after === "string" ? params.after.split("|") : [];
  const cursor = afterId && uuidPattern.test(afterId) && !Number.isNaN(Date.parse(afterSetAt)) ? { afterSetAt, afterId } : null;
  const historyOf = typeof params.history === "string" && uuidPattern.test(params.history) ? params.history : null;

  const [found, levelled, history] = await Promise.all([
    query.length >= 2 ? supabase.rpc("visibility_search", { subject_kind: kind, query }) : null,
    supabase.rpc("visibility_list", {
      subject_kind: kind,
      after_set_at: cursor?.afterSetAt ?? null,
      after_id: cursor?.afterId ?? null,
    }),
    historyOf ? supabase.rpc("visibility_history", { subject_kind: kind, subject: historyOf }) : null,
  ]);
  for (const result of [found, levelled, history]) if (result?.error) throw result.error;
  const rows = levelled.data as Levelled[];
  const last = rows.at(-1);

  return (
    <VStack gap={6}>
      <VStack gap={2}>
        <Heading level={1}>{m.visibility}</Heading>
        <Text color="secondary">{m.visibilityHint}</Text>
      </VStack>
      <KindTabs kind={kind} />
      <SearchForm key={kind} kind={kind} query={query} />
      {found ? <LevelEditor key={`${kind}:${query}`} kind={kind} found={found.data as Found[]} /> : null}

      <VStack gap={2}>
        <Heading level={2}>{m.notAtLevel3}</Heading>
        {rows.length === 0 ? <Text>{m.notAtLevel3Empty}</Text> : null}
        <List hasDividers>
          {rows.map((row) => (
            <ListItem
              key={row.subject_id}
              label={row.name ?? ""}
              description={
                <VStack gap={1}>
                  <Text type="supporting">
                    {`${m.levelNow} ${row.level} · ${m.setBy} ${row.set_by_name ?? ""} · ${new Date(row.set_at).toLocaleDateString("en-IN")}`}
                  </Text>
                  <HStack gap={2}>
                    <Button
                      variant="ghost"
                      label={m.history}
                      href={`/admin/visibility?${new URLSearchParams({ kind, history: row.subject_id })}`}
                    />
                    <ActionForm action={resetVisibilityLevel.bind(null, kind, row.subject_id)}>
                      <SubmitButton variant="ghost" label={m.resetTo3} />
                    </ActionForm>
                  </HStack>
                </VStack>
              }
            />
          ))}
        </List>
        {rows.length === pageSize && last ? (
          <Button
            variant="secondary"
            label={m.nextPage}
            href={`/admin/visibility?${new URLSearchParams({ kind, after: `${last.set_at}|${last.subject_id}` })}`}
          />
        ) : null}
      </VStack>

      {history ? (
        <VStack gap={2}>
          <Heading level={2}>{`${m.historyOf} ${rows.find((row) => row.subject_id === historyOf)?.name ?? ""}`}</Heading>
          {(history.data as Change[]).length === 0 ? <Text>{m.historyEmpty}</Text> : null}
          <List hasDividers>
            {(history.data as Change[]).map((change) => (
              <ListItem
                key={change.id}
                label={`${change.old_level} → ${change.new_level}: ${change.reason}`}
                description={`${change.changed_by_name ?? ""} · ${new Date(change.changed_at).toLocaleString("en-IN")}`}
              />
            ))}
          </List>
        </VStack>
      ) : null}
    </VStack>
  );
}
