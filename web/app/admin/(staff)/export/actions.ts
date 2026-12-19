"use server";

import { redirect } from "next/navigation";
import { refresh } from "next/cache";
import {
  createStaffClient,
  uuidPattern,
} from "../../../../lib/supabase/server";
import { messages } from "../../../../messages/en";
import type { ActionState } from "../../../_components/action-form";
import { datasetsWithContacts, isExportDataset } from "./datasets";

// Each action checks its input here; the database decides who may export (admins only) and logs every request and
// download.

const m = messages.admin;
const isoDate = /^\d{4}-\d{2}-\d{2}$/;

export type ExportRequest = {
  dataset: string;
  from: string;
  to: string;
  includeContacts: boolean;
  reason: string;
};

export async function requestExport(
  request: ExportRequest,
): Promise<ActionState> {
  const { dataset, from, to, includeContacts } = request;
  const reason = request.reason.trim();
  if (!isExportDataset(dataset) || !isoDate.test(from) || !isoDate.test(to))
    return { error: m.exportBadRange };
  if (
    includeContacts &&
    (!datasetsWithContacts.includes(dataset) ||
      reason.length < 3 ||
      reason.length > 300)
  ) {
    return { error: m.exportReasonNeeded };
  }
  const supabase = await createStaffClient("admin");
  const { error } = await supabase.rpc("request_export", {
    dataset,
    from_date: from,
    to_date: to,
    include_contacts: includeContacts,
    reason: includeContacts ? reason : null,
  });
  refresh();
  if (!error) return { error: null, done: m.exportStarted };
  if (error.code === "42501") return { error: m.notAllowed };
  if (error.message === "bad_range") return { error: m.exportBadRange };
  if (error.message === "reason_needed") return { error: m.exportReasonNeeded };
  if (error.message === "too_many") return { error: m.exportTooMany };
  return { error: m.failed };
}

/** Logs the download, then sends the admin to a link that works for one minute. */
export async function downloadExportPart(
  exportId: string,
  part: number,
): Promise<ActionState> {
  if (!uuidPattern.test(exportId) || !Number.isInteger(part) || part < 1)
    return { error: m.failed };
  const supabase = await createStaffClient("admin");
  const logged = await supabase.rpc("log_export_download", {
    export_id: exportId,
    part,
  });
  if (logged.error)
    return { error: logged.error.code === "42501" ? m.notAllowed : m.failed };
  const { data, error } = await supabase.storage
    .from("exports")
    .createSignedUrl(`${exportId}/part-${part}.csv`, 60, {
      download: `procap-export-${exportId.slice(0, 8)}-part-${part}.csv`,
    });
  if (error || !data) return { error: m.failed };
  redirect(data.signedUrl);
}
