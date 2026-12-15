"use server";

import { refresh } from "next/cache";
import type { PostgrestError } from "@supabase/supabase-js";
import { signedInClient, uuidPattern } from "../../../../../lib/supabase/server";
import { messages } from "../../../../../messages/en";
import type { ActionState } from "../../../../_components/action-form";

// Every action checks its input here; the database decides who may do it (company_role and the row rules on posts
// and boosts), so someone not on the company's staff changes nothing.

const m = messages.company;
const isoDate = /^\d{4}-\d{2}-\d{2}$/;
const maxFullPhotoBytes = 2 * 1024 * 1024;
const maxPreviewBytes = 512 * 1024;
const dayMs = 24 * 60 * 60 * 1000;

function failure(error: PostgrestError): ActionState {
  refresh();
  if (error.message === "rate_limited") return { error: m.adsRateLimited };
  if (error.code === "42501") return { error: m.notMember };
  // boosts_one_active_per_post: one waiting or running boost per post.
  if (error.code === "23505") return { error: m.boostDuplicate };
  return { error: messages.admin.failed };
}

/** Today in India, as yyyy-mm-dd: boosts run by India's calendar. */
function todayInIndia() {
  return new Date().toLocaleDateString("en-CA", { timeZone: "Asia/Kolkata" });
}

function isPhotoSide(value: number) {
  return Number.isInteger(value) && value >= 1 && value <= 99999;
}

/** The file really is a JPEG (its first bytes), whatever type the browser claimed: the bucket is public. */
async function isJpeg(file: File) {
  const start = new Uint8Array(await file.slice(0, 3).arrayBuffer());
  return start[0] === 0xff && start[1] === 0xd8 && start[2] === 0xff;
}

/** A post written as the company, with an optional photo the browser already shrank to a full JPEG and a preview. */
export async function createCompanyPost(companyId: string, _previous: ActionState, form: FormData): Promise<ActionState> {
  const body = String(form.get("body") ?? "").trim();
  const full = form.get("photo");
  const preview = form.get("preview");
  const width = Number(form.get("width"));
  const height = Number(form.get("height"));
  const hasPhoto = full instanceof File && full.size > 0;
  if (!uuidPattern.test(companyId) || body.length > 2000 || (body === "" && !hasPhoto)) return { error: m.postInvalid };
  const { supabase, userId } = await signedInClient("/company/login");
  const photos: { id: string; width: number; height: number }[] = [];
  if (hasPhoto) {
    const photoValid =
      preview instanceof File &&
      full.type === "image/jpeg" &&
      preview.type === "image/jpeg" &&
      full.size <= maxFullPhotoBytes &&
      preview.size <= maxPreviewBytes &&
      isPhotoSide(width) &&
      isPhotoSide(height) &&
      (await isJpeg(full)) &&
      (await isJpeg(preview));
    if (!photoValid) return { error: m.photoInvalid };
    // 32 hex characters, the form posts.photos expects. Files go in the writer's own folder, as in the app.
    const id = crypto.randomUUID().replaceAll("-", "");
    const bucket = supabase.storage.from("post-photos");
    const options = { contentType: "image/jpeg", cacheControl: "31536000" };
    const uploads = await Promise.all([
      bucket.upload(`${userId}/${id}`, full, options),
      bucket.upload(`${userId}/${id}-preview`, preview, options),
    ]);
    // A file left behind by a failed post is removed by the nightly orphan job.
    if (uploads.some((upload) => upload.error)) return { error: messages.admin.failed };
    photos.push({ id, width, height });
  }
  const { error } = await supabase
    .from("posts")
    .insert({ body: body === "" ? null : body, photos, company_id: companyId });
  if (error) return failure(error);
  refresh();
  return { error: null, done: m.posted };
}

/** Sends a boost for review: which post, who sees it, the days and the budget. */
export async function createBoost(companyId: string, _previous: ActionState, form: FormData): Promise<ActionState> {
  const postId = String(form.get("postId") ?? "");
  const cities = form.getAll("cities").map(String);
  const minLevel = Number(form.get("minLevel") ?? "1");
  const types = form.getAll("propertyTypes").map(String);
  const localities = String(form.get("localities") ?? "")
    .split(",")
    .map((locality) => locality.trim().toLowerCase())
    .filter((locality) => locality !== "");
  const budget = Number(form.get("budget"));
  const startsOn = String(form.get("startsOn") ?? "");
  const endsOn = String(form.get("endsOn") ?? "");
  const interests = [...types.map((type) => `property_type:${type}`), ...localities.map((locality) => `locality:${locality}`)];
  // ISO dates compare correctly as text.
  const valid =
    uuidPattern.test(companyId) &&
    uuidPattern.test(postId) &&
    cities.every((city) => Object.hasOwn(messages.cities, city)) &&
    Number.isInteger(minLevel) &&
    Object.hasOwn(m.ranks, minLevel) &&
    types.every((type) => Object.hasOwn(m.propertyTypes, type)) &&
    localities.every((locality) => locality.length <= 60 && !locality.includes(":")) &&
    interests.length <= 20 &&
    Number.isInteger(budget) &&
    budget >= 100 &&
    budget <= 1_000_000 &&
    isoDate.test(startsOn) &&
    isoDate.test(endsOn) &&
    startsOn >= todayInIndia() &&
    endsOn >= startsOn &&
    Date.parse(endsOn) - Date.parse(startsOn) < 90 * dayMs;
  if (!valid) return { error: m.boostInvalid };
  const { supabase } = await signedInClient("/company/login");
  const { error } = await supabase.from("boosts").insert({
    company_id: companyId,
    post_id: postId,
    cities,
    min_level: minLevel,
    interests,
    starts_on: startsOn,
    ends_on: endsOn,
    budget_paise: budget * 100,
  });
  if (error) return failure(error);
  refresh();
  return { error: null, done: m.boostSent };
}

/** Stops a boost that is waiting or running. */
export async function stopBoost(boostId: string): Promise<ActionState> {
  if (!uuidPattern.test(boostId)) return { error: messages.admin.failed };
  const { supabase } = await signedInClient("/company/login");
  const { data, error } = await supabase.from("boosts").update({ status: "stopped" }).eq("id", boostId).select("id");
  if (error) return failure(error);
  refresh();
  return data.length === 0 ? { error: messages.admin.failed } : { error: null };
}
