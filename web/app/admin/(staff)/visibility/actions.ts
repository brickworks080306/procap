"use server";

import { refresh } from "next/cache";
import { createStaffClient, uuidPattern } from "../../../../lib/supabase/server";
import { messages } from "../../../../messages/en";
import type { ActionState } from "../../../_components/action-form";
import { isVisibilityKind, type LevelChange } from "./kinds";

// Each action checks its input here; the database decides who may change levels (admins and moderators).

const m = messages.admin;

export type SetLevelResult = { error: string } | { changes: LevelChange[] };

/** Gives every ticked profile one level. Returns each one that changed with its old level, for undo. */
export async function setVisibilityLevel(kind: string, ids: string[], level: number, reason: string): Promise<SetLevelResult> {
  if (!isVisibilityKind(kind) || !Number.isInteger(level) || level < 1 || level > 5) return { error: m.failed };
  if (ids.length === 0) return { error: m.visibilityNothingTicked };
  if (ids.length > 100 || !ids.every((id) => uuidPattern.test(id))) return { error: m.failed };
  const why = reason.trim();
  if (why.length < 3 || why.length > 300) return { error: m.visibilityReasonNeeded };
  const supabase = await createStaffClient("admin");
  const { data, error } = await supabase.rpc("set_visibility_level", {
    subject_kind: kind,
    subject_ids: ids,
    level_to_set: level,
    reason: why,
  });
  refresh();
  if (error) return { error: error.code === "42501" ? m.notAllowed : m.failed };
  return { changes: data as LevelChange[] };
}

/** Puts each changed profile back to the level it had before the last save. */
export async function undoVisibilityLevels(kind: string, changes: LevelChange[]): Promise<SetLevelResult> {
  for (const level of new Set(changes.map((change) => change.old_level))) {
    const ids = changes.filter((change) => change.old_level === level).map((change) => change.subject_id);
    const result = await setVisibilityLevel(kind, ids, level, m.undoReason);
    if ("error" in result) return result;
  }
  return { changes: [] };
}

export async function resetVisibilityLevel(kind: string, id: string): Promise<ActionState> {
  const result = await setVisibilityLevel(kind, [id], 3, m.resetReason);
  return "error" in result ? { error: result.error } : { error: null };
}
