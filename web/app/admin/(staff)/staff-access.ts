import "server-only";
import { cache } from "react";
import { signedInClient } from "../../../lib/supabase/server";

export type StaffRole = "moderator" | "verifier" | "admin";

export type StaffPage =
  | "reports"
  | "approvals"
  | "courses"
  | "visibility"
  | "verifications"
  | "businesses"
  | "staff"
  | "growth"
  | "experiments"
  | "heatmaps"
  | "companies"
  | "export";

/** Which pages each role opens. The database enforces the same rule on every action; this only shapes the menu. */
export const pagesFor: Record<StaffRole, readonly StaffPage[]> = {
  moderator: ["reports", "approvals", "courses", "visibility"],
  verifier: ["verifications", "businesses"],
  admin: [
    "reports",
    "approvals",
    "courses",
    "visibility",
    "verifications",
    "businesses",
    "staff",
    "companies",
    "growth",
    "experiments",
    "heatmaps",
    "export",
  ],
};

/** The signed-in staff member's client, id and role. Sends anyone not signed in to the sign-in page; role is null for a
 * signed-in person who is not staff. Cached per request, because the layout and the page both ask. */
export const staffSession = cache(async () => {
  const { supabase, userId } = await signedInClient("/admin/login");
  const { data: role, error } = await supabase.rpc("my_staff_role");
  if (error) throw error;
  return { supabase, userId, role: role as StaffRole | null };
});
