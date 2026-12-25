"use server";

import { refresh } from "next/cache";
import { redirect } from "next/navigation";
import type { PostgrestError } from "@supabase/supabase-js";
import { createStaffClient, personIdByShareCode, uuidPattern } from "../../../lib/supabase/server";
import { sendEmail } from "../../../lib/email";
import { messages } from "../../../messages/en";
import type { ActionState as StaffActionState } from "../../_components/action-form";

// Every action checks its input here and leaves the decision on who may do it to the database, which refuses anyone
// without the right staff role.

const m = messages.admin;
const done: StaffActionState = { error: null };

function failure(error: PostgrestError): StaffActionState {
  // The list on screen is out of date in each of these cases, so it is refreshed too.
  refresh();
  if (error.code === "42501") return { error: m.notAllowed };
  if (error.message === "nothing_to_resolve" || error.message === "request_not_found") return { error: m.alreadyDecided };
  if (error.message === "invalid_person") return { error: m.cannotRemoveSelf };
  return { error: m.failed };
}

export async function signOut() {
  const supabase = await createStaffClient("admin");
  // This browser only: Supabase's default would also sign the person out of the app on their phone.
  await supabase.auth.signOut({ scope: "local" });
  redirect("/admin/login");
}

export async function resolveReports(
  subjectType: string,
  subjectId: string,
  _previous: StaffActionState,
  form: FormData,
): Promise<StaffActionState> {
  const action = form.get("action");
  if (!Object.hasOwn(m.subjectTypes, subjectType) || !uuidPattern.test(subjectId)) return { error: m.failed };
  if (action !== "remove" && action !== "warn" && action !== "dismiss") return { error: m.failed };
  const supabase = await createStaffClient("admin");
  const { error } = await supabase.rpc("resolve_reports", { subject_type: subjectType, subject_id: subjectId, action });
  if (error) return failure(error);
  refresh();
  return done;
}

export async function reviewVerification(
  requestId: number,
  _previous: StaffActionState,
  form: FormData,
): Promise<StaffActionState> {
  const decision = form.get("decision");
  const reason = String(form.get("reason") ?? "").trim();
  if (!Number.isSafeInteger(requestId) || requestId <= 0) return { error: m.failed };
  if (decision !== "approve" && decision !== "reject") return { error: m.failed };
  if (decision === "reject" && (reason === "" || reason.length > 500)) return { error: m.rejectReasonNeeded };
  const supabase = await createStaffClient("admin");
  const { error } = await supabase.rpc("review_verification", {
    request_id: requestId,
    approve: decision === "approve",
    reason: decision === "reject" ? reason : null,
  });
  if (error) return failure(error);
  refresh();
  return done;
}

/** Approving creates the company with the applicant as owner (in the database), then emails them. A failed email does
 * not undo the approval: the app has already told them, and the panel says the email did not go. */
export async function reviewBusiness(
  applicationId: number,
  _previous: StaffActionState,
  form: FormData,
): Promise<StaffActionState> {
  const decision = form.get("decision");
  const reason = String(form.get("reason") ?? "").trim();
  if (!Number.isSafeInteger(applicationId) || applicationId <= 0) return { error: m.failed };
  if (decision !== "approve" && decision !== "reject") return { error: m.failed };
  if (decision === "reject" && (reason === "" || reason.length > 500)) return { error: m.rejectReasonNeeded };
  const supabase = await createStaffClient("admin");
  const { data, error } = await supabase.rpc("review_business_application", {
    application: applicationId,
    approve: decision === "approve",
    reason: decision === "reject" ? reason : null,
  });
  if (error) {
    if (error.message === "gst_already_registered") return { error: m.business.gstTaken };
    return failure(error);
  }
  refresh();
  if (decision === "reject") return done;
  const [approved] = data as { email: string; owner_name: string; legal_name: string }[];
  const email = m.business.welcomeEmail;
  try {
    const sent = await sendEmail(approved.email, email.subject, email.body(approved.owner_name, approved.legal_name));
    return sent ? done : { error: null, notice: m.business.emailNotSetUp };
  } catch {
    return { error: null, notice: m.business.emailFailed };
  }
}

export async function reviewBoost(boostId: string, _previous: StaffActionState, form: FormData): Promise<StaffActionState> {
  const decision = form.get("decision");
  const note = String(form.get("note") ?? "").trim();
  if (!uuidPattern.test(boostId) || (decision !== "approve" && decision !== "reject")) return { error: m.failed };
  if (decision === "reject" && (note === "" || note.length > 500)) return { error: m.rejectReasonNeeded };
  const supabase = await createStaffClient("admin");
  const { error } = await supabase.rpc("review_boost", {
    boost: boostId,
    approve: decision === "approve",
    note: decision === "reject" ? note : null,
  });
  if (error?.message === "boost_not_found") return { error: m.alreadyDecided };
  if (error?.message === "own_company") return { error: m.ownBoost };
  if (error) return failure(error);
  refresh();
  return done;
}

export async function reviewCourse(courseId: string, _previous: StaffActionState, form: FormData): Promise<StaffActionState> {
  const decision = form.get("decision");
  const note = String(form.get("note") ?? "").trim();
  if (!uuidPattern.test(courseId) || (decision !== "approve" && decision !== "reject")) return { error: m.failed };
  if (decision === "reject" && (note === "" || note.length > 500)) return { error: m.rejectReasonNeeded };
  const supabase = await createStaffClient("admin");
  const { error } = await supabase.rpc("review_course", {
    course: courseId,
    approve: decision === "approve",
    note: decision === "reject" ? note : null,
  });
  if (error?.message === "course_not_found") return { error: m.alreadyDecided };
  if (error?.message === "own_course") return { error: m.ownCourse };
  if (error) return failure(error);
  refresh();
  return done;
}

export async function addStaff(_previous: StaffActionState, form: FormData): Promise<StaffActionState> {
  const role = String(form.get("role") ?? "");
  if (!Object.hasOwn(m.roles, role)) return { error: m.failed };
  const supabase = await createStaffClient("admin");
  const person = await personIdByShareCode(supabase, String(form.get("shareCode") ?? ""));
  if (!person) return { error: m.shareCodeInvalid };
  const { error } = await supabase.rpc("set_staff_role", { person, new_role: role });
  if (error) return failure(error);
  refresh();
  return done;
}

export async function createCompany(_previous: StaffActionState, form: FormData): Promise<StaffActionState> {
  const name = String(form.get("name") ?? "").trim();
  const city = String(form.get("city") ?? "");
  if (name === "" || name.length > 120) return { error: m.companyNameInvalid };
  if (!Object.hasOwn(messages.cities, city) && city !== "other") return { error: m.failed };
  const supabase = await createStaffClient("admin");
  const owner = await personIdByShareCode(supabase, String(form.get("ownerCode") ?? ""));
  if (!owner) return { error: m.shareCodeInvalid };
  const { error } = await supabase.rpc("create_company", { name, city, owner });
  if (error) return failure(error);
  refresh();
  return done;
}

export async function removeStaff(person: string): Promise<StaffActionState> {
  if (!uuidPattern.test(person)) return { error: m.failed };
  const supabase = await createStaffClient("admin");
  const { error } = await supabase.rpc("set_staff_role", { person, new_role: null });
  if (error) return failure(error);
  refresh();
  return done;
}
