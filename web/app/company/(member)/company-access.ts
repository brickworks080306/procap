import "server-only";
import { cache } from "react";
import { signedInClient, uuidPattern } from "../../../lib/supabase/server";
import type { messages } from "../../../messages/en";

export type CompanyRole = keyof typeof messages.company.roles;
export type Company = {
  id: string;
  name: string;
  city: string;
  logo_path: string | null;
  about: string | null;
  follower_count: number;
};

/** The signed-in person's client, the company and their role in it, or null when it is not their company. A ProCap
 * admin may open every company as its owner (`asAdmin`); the database gives them the same rights. Cached per request,
 * because the layout and the page both ask. */
export const companyAccess = cache(async (companyId: string) => {
  const { supabase, userId } = await signedInClient("/company/login");
  if (!uuidPattern.test(companyId)) return null;
  const [company, membership] = await Promise.all([
    supabase.from("companies").select("id, name, city, logo_path, about, follower_count").eq("id", companyId).maybeSingle<Company>(),
    // Only the company's own staff can read its member list, so no row means "not your company".
    supabase
      .from("company_members")
      .select("role")
      .eq("company_id", companyId)
      .eq("user_id", userId)
      .maybeSingle<{ role: CompanyRole }>(),
  ]);
  if (company.error) throw company.error;
  if (membership.error) throw membership.error;
  if (!company.data) return null;
  if (membership.data) return { supabase, userId, company: company.data, role: membership.data.role, asAdmin: false };
  const { data: staffRole, error } = await supabase.rpc("my_staff_role");
  if (error) throw error;
  if (staffRole !== "admin") return null;
  return { supabase, userId, company: company.data, role: "owner" as CompanyRole, asAdmin: true };
});
