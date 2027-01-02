import { Badge } from "@astryxdesign/core/Badge";
import type { ISODateString } from "@astryxdesign/core/Calendar";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { List, ListItem } from "@astryxdesign/core/List";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { ActionForm } from "../../../_components/action-form";
import { staffSession } from "../staff-access";
import { downloadExportPart } from "./actions";
import { isExportDataset } from "./datasets";
import { ExportForm } from "./export-form";
import { SubmitButton } from "../../../_components/submit-button";

const m = messages.admin;
const recentCount = 20;

type ExportRow = {
  id: string;
  dataset: string;
  from_date: string;
  to_date: string;
  include_contacts: boolean;
  status: "queued" | "building" | "ready" | "failed";
  parts: number;
  row_count: number;
  created_at: string;
};

const statusVariant = {
  queued: "neutral",
  building: "info",
  ready: "success",
  failed: "error",
} as const;

/** India's date, n days back, as YYYY-MM-DD. */
function indiaDate(daysBack: number): ISODateString {
  return new Date(Date.now() - daysBack * 86_400_000).toLocaleDateString(
    "en-CA",
    { timeZone: "Asia/Kolkata" },
  ) as ISODateString;
}

/** Download People, Posts, Boosts, Companies or daily activity as spreadsheets. Admins only. */
export default async function ExportPage() {
  const { supabase, role } = await staffSession();
  if (role !== "admin") return <Text>{m.notAllowed}</Text>;
  const { data, error } = await supabase
    .from("admin_exports")
    .select(
      "id, dataset, from_date, to_date, include_contacts, status, parts, row_count, created_at",
    )
    .order("created_at", { ascending: false })
    .order("id", { ascending: false })
    .limit(recentCount);
  if (error) throw error;
  const exports = data as ExportRow[];

  return (
    <VStack gap={6}>
      <VStack gap={2}>
        <Heading level={1}>{m.export}</Heading>
        <Text color="secondary">{m.exportHint}</Text>
      </VStack>
      <ExportForm
        today={indiaDate(0)}
        monthAgo={indiaDate(30)}
        yearAgo={indiaDate(366)}
      />

      <VStack gap={2}>
        <Heading level={2}>{m.exportRecent}</Heading>
        {exports.length === 0 ? <Text>{m.exportEmpty}</Text> : null}
        <List hasDividers>
          {exports.map((each) => (
            <ListItem
              key={each.id}
              label={
                <Text>{`${isExportDataset(each.dataset) ? m.exportDatasets[each.dataset] : each.dataset} · ${each.from_date} – ${each.to_date}`}</Text>
              }
              description={
                <VStack gap={2}>
                  <Text type="supporting">
                    {[
                      `${each.row_count.toLocaleString("en-IN")} ${m.exportRows}`,
                      each.include_contacts ? m.exportWithContacts : null,
                      new Date(each.created_at).toLocaleString("en-IN", {
                        timeZone: "Asia/Kolkata",
                      }),
                    ]
                      .filter(Boolean)
                      .join(" · ")}
                  </Text>
                  <HStack gap={2} vAlign="center" wrap="wrap">
                    <Badge
                      variant={statusVariant[each.status]}
                      label={m.exportStatus[each.status]}
                    />
                    {each.status === "ready"
                      ? Array.from({ length: each.parts }, (_, i) => i + 1).map(
                          (part) => (
                            <ActionForm
                              key={part}
                              action={downloadExportPart.bind(
                                null,
                                each.id,
                                part,
                              )}
                            >
                              <SubmitButton
                                variant="secondary"
                                label={
                                  each.parts === 1
                                    ? m.exportDownload
                                    : `${m.exportPart} ${part}`
                                }
                              />
                            </ActionForm>
                          ),
                        )
                      : null}
                  </HStack>
                </VStack>
              }
            />
          ))}
        </List>
      </VStack>
    </VStack>
  );
}
