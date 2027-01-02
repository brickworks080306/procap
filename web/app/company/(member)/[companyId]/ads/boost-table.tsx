"use client";

import { Link } from "@astryxdesign/core/Link";
import { proportional, Table, type TableColumn } from "@astryxdesign/core/Table";
import { Text } from "@astryxdesign/core/Text";
import { Token } from "@astryxdesign/core/Token";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../../messages/en";
import { ActionForm } from "../../../../_components/action-form";
import { SubmitButton } from "../../../../_components/submit-button";
import { stopBoost } from "./actions";

const m = messages.company;

export type BoostStatus = keyof typeof m.boostStatus;
export type BoostRow = {
  id: string;
  post: string;
  status: BoostStatus;
  reviewNote: string | null;
  days: string;
  budget: string;
  spend: string;
  views: number;
  reach: number;
  clicks: number;
  leads: number;
};

const statusColor: Record<BoostStatus, "default" | "green" | "red" | "gray" | "blue"> = {
  pending: "blue",
  approved: "green",
  rejected: "red",
  stopped: "gray",
  finished: "default",
};

/** Each boost's results, with Stop while it can still be stopped. Scrolls sideways on a phone. A client component,
 * because a server page cannot hand the table functions that draw its cells. */
export function BoostTable({ rows, home }: { rows: BoostRow[]; home: string }) {
  const header = m.boostColumns;
  const wide = proportional(2, { minWidth: 180 });
  const narrow = proportional(1, { minWidth: 100 });
  const columns: TableColumn<BoostRow>[] = [
    { key: "post", header: header.post, width: wide },
    {
      key: "status",
      header: header.status,
      width: wide,
      renderCell: (row) => (
        <VStack gap={1}>
          <Token label={m.boostStatus[row.status]} color={statusColor[row.status]} />
          {row.reviewNote ? <Text color="secondary">{row.reviewNote}</Text> : null}
          {row.status === "pending" || row.status === "approved" ? (
            <ActionForm action={stopBoost.bind(null, row.id)}>
              <SubmitButton variant="ghost" label={m.stopBoost} />
            </ActionForm>
          ) : null}
        </VStack>
      ),
    },
    { key: "days", header: header.days, width: wide },
    { key: "budget", header: header.budget, width: narrow },
    { key: "spend", header: header.spend, width: narrow },
    { key: "views", header: header.views, width: narrow },
    { key: "reach", header: header.reach, width: narrow },
    { key: "clicks", header: header.clicks, width: narrow },
    {
      key: "leads",
      header: header.leads,
      width: narrow,
      renderCell: (row) => <Link href={`${home}/ads/${row.id}`}>{String(row.leads)}</Link>,
    },
  ];
  return <Table data={rows} columns={columns} idKey="id" />;
}
