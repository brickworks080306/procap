"use server";

import { refresh } from "next/cache";
import { redirect } from "next/navigation";
import type { PostgrestError } from "@supabase/supabase-js";
import { createCompanyClient, personIdByShareCode, uuidPattern } from "../../../lib/supabase/server";
import { messages } from "../../../messages/en";
import type { ActionState } from "../../_components/action-form";

// Every action checks its input here; the database decides who may do it (company_role and the row rules), so a
// person who is not on the company's staff changes nothing.

const m = messages.company;
const done: ActionState = { error: null, done: m.saved };
const logoTypes: Record<string, string> = { "image/jpeg": "jpg", "image/png": "png" };
const maxLogoBytes = 512 * 1024;

function failure(error: PostgrestError | { message: string; code?: string }): ActionState {
  refresh();
  if (error.code === "42501" || error.message === "not_company_owner") return { error: m.ownersOnly };
  if (error.message === "last_owner") return { error: m.lastOwner };
  if (error.message === "person_not_found") return { error: messages.admin.shareCodeInvalid };
  if (error.message === "monthly_limit") return { error: m.monthlyLimit };
  if (error.message === "request_open") return { error: m.requestOpen };
  if (error.message === "too_many_tries") return { error: messages.admin.tooManyTries };
  return { error: messages.admin.failed };
}

export async function signOut() {
  const supabase = await createCompanyClient();
  // This browser only: Supabase's default would also sign the person out of the app on their phone.
  await supabase.auth.signOut({ scope: "local" });
  redirect("/company/login");
}

export async function saveAbout(companyId: string, _previous: ActionState, form: FormData): Promise<ActionState> {
  const about = String(form.get("about") ?? "").trim();
  if (!uuidPattern.test(companyId) || about.length > 2000) return { error: messages.admin.failed };
  const supabase = await createCompanyClient();
  const { data, error } = await supabase
    .from("companies")
    .update({ about: about === "" ? null : about })
    .eq("id", companyId)
    .select("id");
  if (error) return failure(error);
  if (data.length === 0) return { error: m.ownersOnly };
  refresh();
  return done;
}

export async function uploadLogo(companyId: string, _previous: ActionState, form: FormData): Promise<ActionState> {
  const logo = form.get("logo");
  if (!uuidPattern.test(companyId) || !(logo instanceof File)) return { error: m.logoInvalid };
  const extension = logoTypes[logo.type];
  if (!extension || logo.size > maxLogoBytes) return { error: m.logoInvalid };
  const supabase = await createCompanyClient();
  const { data: company, error: readError } = await supabase
    .from("companies")
    .select("logo_path")
    .eq("id", companyId)
    .single<{ logo_path: string | null }>();
  if (readError) return failure(readError);
  const path = `${companyId}/${crypto.randomUUID()}.${extension}`;
  const { error: uploadError } = await supabase.storage.from("company-logos").upload(path, logo, { contentType: logo.type });
  if (uploadError) return { error: m.ownersOnly };
  const { error } = await supabase.from("companies").update({ logo_path: path }).eq("id", companyId);
  if (error) return failure(error);
  // The old logo is no longer shown anywhere. If this delete fails, the new logo is still saved, and the nightly orphan
  // job (private.queue_orphan_files) removes the old file, so the person is not shown an error for it.
  if (company.logo_path) await supabase.storage.from("company-logos").remove([company.logo_path]);
  refresh();
  return done;
}

export async function addProject(companyId: string, _previous: ActionState, form: FormData): Promise<ActionState> {
  const name = String(form.get("name") ?? "").trim();
  const locality = String(form.get("locality") ?? "").trim();
  if (!uuidPattern.test(companyId)) return { error: messages.admin.failed };
  if (name === "" || name.length > 120 || locality.length > 120) return { error: m.projectNameInvalid };
  const supabase = await createCompanyClient();
  const { error } = await supabase
    .from("company_projects")
    .insert({ company_id: companyId, name, locality: locality === "" ? null : locality });
  if (error) return failure(error);
  refresh();
  return { error: null, done: m.projectAdded };
}

export async function removeProject(projectId: string): Promise<ActionState> {
  if (!uuidPattern.test(projectId)) return { error: messages.admin.failed };
  const supabase = await createCompanyClient();
  const { data, error } = await supabase.from("company_projects").delete().eq("id", projectId).select("id");
  if (error) return failure(error);
  refresh();
  // Nothing removed: someone removed it first, or this person may not; the refreshed list shows which.
  if (data.length === 0) return { error: messages.admin.failed };
  return { error: null, done: m.projectRemoved };
}

const isoDate = /^\d{4}-\d{2}-\d{2}$/;

export async function addOffer(companyId: string, _previous: ActionState, form: FormData): Promise<ActionState> {
  const title = String(form.get("title") ?? "").trim();
  const kind = String(form.get("kind") ?? "");
  const details = String(form.get("details") ?? "").trim();
  const startsOn = String(form.get("startsOn") ?? "");
  const endsOn = String(form.get("endsOn") ?? "");
  if (!uuidPattern.test(companyId) || !Object.hasOwn(m.offerKinds, kind)) return { error: messages.admin.failed };
  // ISO dates compare correctly as text.
  const datesValid = isoDate.test(startsOn) && isoDate.test(endsOn) && endsOn >= startsOn;
  if (title === "" || title.length > 120 || details.length > 2000 || !datesValid) return { error: m.offerInvalid };
  const supabase = await createCompanyClient();
  const { error } = await supabase.from("company_offers").insert({
    company_id: companyId,
    kind,
    title,
    details: details === "" ? null : details,
    starts_on: startsOn,
    ends_on: endsOn,
  });
  if (error) return failure(error);
  refresh();
  return done;
}

export async function removeOffer(offerId: string): Promise<ActionState> {
  if (!uuidPattern.test(offerId)) return { error: messages.admin.failed };
  const supabase = await createCompanyClient();
  const { error } = await supabase.from("company_offers").delete().eq("id", offerId);
  if (error) return failure(error);
  refresh();
  return done;
}

export async function sendContactRequest(
  companyId: string,
  personId: string,
  _previous: ActionState,
  form: FormData,
): Promise<ActionState> {
  const message = String(form.get("message") ?? "").trim();
  if (!uuidPattern.test(companyId) || !uuidPattern.test(personId)) return { error: messages.admin.failed };
  if (message === "" || message.length > 1000) return { error: m.contactInvalid };
  const supabase = await createCompanyClient();
  const { error } = await supabase.rpc("send_contact_request", { company: companyId, person: personId, message });
  // Here a missing person means they turned off "Let companies find me" since the search.
  if (error?.message === "person_not_found") return { error: m.notFindable };
  if (error) return failure(error);
  refresh();
  return { error: null, done: m.contactSent };
}

export async function addMember(companyId: string, _previous: ActionState, form: FormData): Promise<ActionState> {
  const role = String(form.get("role") ?? "");
  if (!uuidPattern.test(companyId) || !Object.hasOwn(m.roles, role)) return { error: messages.admin.failed };
  const supabase = await createCompanyClient();
  const person = await personIdByShareCode(supabase, String(form.get("shareCode") ?? ""));
  if (!person) return { error: messages.admin.shareCodeInvalid };
  const { error } = await supabase.rpc("add_company_member", { company: companyId, person, new_role: role });
  if (error) return failure(error);
  refresh();
  return done;
}

/** Invites a person by their profile code, or approves them if they already asked to join. */
export async function inviteAssociate(companyId: string, _previous: ActionState, form: FormData): Promise<ActionState> {
  if (!uuidPattern.test(companyId)) return { error: messages.admin.failed };
  const supabase = await createCompanyClient();
  const person = await personIdByShareCode(supabase, String(form.get("shareCode") ?? ""));
  if (!person) return { error: messages.admin.shareCodeInvalid };
  return associateStatus(await supabase.rpc("invite_associate", { company: companyId, person }));
}

export async function approveAssociate(companyId: string, person: string): Promise<ActionState> {
  if (!uuidPattern.test(companyId) || !uuidPattern.test(person)) return { error: messages.admin.failed };
  const supabase = await createCompanyClient();
  return associateStatus(await supabase.rpc("invite_associate", { company: companyId, person }));
}

/** Removes an associate, declines a request to join or cancels an invite; the database keeps the history. */
export async function removeAssociate(companyId: string, person: string): Promise<ActionState> {
  if (!uuidPattern.test(companyId) || !uuidPattern.test(person)) return { error: messages.admin.failed };
  const supabase = await createCompanyClient();
  const { error } = await supabase.rpc("remove_associate", { company: companyId, person });
  if (error) return failure(error);
  refresh();
  return { error: null, done: m.associateRemoved };
}

function associateStatus({ data, error }: { data: unknown; error: PostgrestError | null }): ActionState {
  if (error) return failure(error);
  refresh();
  return { error: null, done: data === "active" ? m.associateAdded : m.associateInvited };
}

export async function removeMember(companyId: string, person: string): Promise<ActionState> {
  if (!uuidPattern.test(companyId) || !uuidPattern.test(person)) return { error: messages.admin.failed };
  const supabase = await createCompanyClient();
  const { error } = await supabase.rpc("remove_company_member", { company: companyId, person });
  if (error) return failure(error);
  refresh();
  return done;
}
