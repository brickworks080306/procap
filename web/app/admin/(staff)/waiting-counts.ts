import "server-only";
import { cache } from "react";
import { staffSession } from "./staff-access";

/** The queues return at most this many rows, so a full page shows as "50+". */
const queueLimit = 50;

export type QueuePage = "reports" | "approvals" | "courses" | "verifications" | "businesses";

/** How much waits in each queue the staff member works on, as shown on a badge: "3", "50+". A queue their role
 * does not open is left out; an empty one is "0". Cached per request, because the menu and the Overview both ask. */
export const waitingCounts = cache(async (): Promise<Partial<Record<QueuePage, string>>> => {
  const { supabase, role } = await staffSession();
  if (!role) return {};
  const reviewsContent = role !== "verifier";
  const checksRera = role !== "moderator";
  const [reports, approvals, courses, verifications, businesses] = await Promise.all([
    reviewsContent ? supabase.rpc("moderation_queue").select("subject_id") : null,
    reviewsContent ? supabase.from("boosts").select("id").eq("status", "pending").limit(queueLimit) : null,
    reviewsContent ? supabase.from("courses").select("id").eq("status", "pending").limit(queueLimit) : null,
    checksRera ? supabase.rpc("verification_queue").select("request_id") : null,
    checksRera ? supabase.rpc("business_queue").select("application_id") : null,
  ]);
  const counts: Partial<Record<QueuePage, string>> = {};
  for (const [page, result] of [
    ["reports", reports],
    ["approvals", approvals],
    ["courses", courses],
    ["verifications", verifications],
    ["businesses", businesses],
  ] as const) {
    if (!result) continue;
    if (result.error) throw result.error;
    const rows = Array.isArray(result.data) ? result.data.length : 0;
    counts[page] = rows >= queueLimit ? `${queueLimit}+` : String(rows);
  }
  return counts;
});
