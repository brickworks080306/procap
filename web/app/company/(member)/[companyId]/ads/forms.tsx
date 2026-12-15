"use client";

import { startTransition, useActionState, useState } from "react";
import { Banner } from "@astryxdesign/core/Banner";
import { Button } from "@astryxdesign/core/Button";
import type { ISODateString } from "@astryxdesign/core/Calendar";
import { DateInput } from "@astryxdesign/core/DateInput";
import { FileInput } from "@astryxdesign/core/FileInput";
import { HStack } from "@astryxdesign/core/HStack";
import { MultiSelector } from "@astryxdesign/core/MultiSelector";
import { Selector } from "@astryxdesign/core/Selector";
import { Text } from "@astryxdesign/core/Text";
import { TextArea } from "@astryxdesign/core/TextArea";
import { TextInput } from "@astryxdesign/core/TextInput";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../../messages/en";
import type { ActionState } from "../../../../_components/action-form";
import { createBoost, createCompanyPost } from "./actions";

const m = messages.company;
const maxPickedPhotoBytes = 10 * 1024 * 1024;

/** [file] redrawn as a JPEG whose longer side is at most [maxSide]. Redrawing also drops the photo's hidden details
 * (EXIF), such as where it was taken: post photos are public. */
async function shrinkPhoto(file: File, maxSide: number, quality: number) {
  const bitmap = await createImageBitmap(file);
  const scale = Math.min(1, maxSide / Math.max(bitmap.width, bitmap.height));
  const width = Math.max(1, Math.round(bitmap.width * scale));
  const height = Math.max(1, Math.round(bitmap.height * scale));
  const canvas = new OffscreenCanvas(width, height);
  canvas.getContext("2d")?.drawImage(bitmap, 0, 0, width, height);
  bitmap.close();
  return { blob: await canvas.convertToBlob({ type: "image/jpeg", quality }), width, height };
}

function Result({ state }: { state: ActionState }) {
  if (state.error) return <Banner status="error" title={state.error} />;
  return state.done ? <Banner status="success" title={state.done} /> : null;
}

/** Text, a photo, or both, posted as the company. The photo is made smaller here, as the app does, before upload. */
export function NewPostForm({ companyId }: { companyId: string }) {
  const [body, setBody] = useState("");
  const [photo, setPhoto] = useState<File | null>(null);
  const [photoError, setPhotoError] = useState(false);
  const [state, post, posting] = useActionState(createCompanyPost.bind(null, companyId), { error: null });
  async function send() {
    const form = new FormData();
    form.set("body", body);
    setPhotoError(false);
    if (photo) {
      try {
        const [full, preview] = await Promise.all([shrinkPhoto(photo, 1600, 0.8), shrinkPhoto(photo, 540, 0.7)]);
        form.set("photo", new File([full.blob], "photo.jpg", { type: "image/jpeg" }));
        form.set("preview", new File([preview.blob], "preview.jpg", { type: "image/jpeg" }));
        form.set("width", String(preview.width));
        form.set("height", String(preview.height));
      } catch {
        setPhotoError(true);
        return;
      }
    }
    startTransition(() => post(form));
  }
  return (
    <VStack gap={2}>
      <TextArea label={m.postBodyLabel} value={body} onChange={setBody} rows={4} maxLength={2000} />
      <FileInput
        label={m.postPhotoLabel}
        accept="image/jpeg,image/png"
        maxSize={maxPickedPhotoBytes}
        value={photo}
        onChange={(files) => setPhoto(Array.isArray(files) ? (files[0] ?? null) : files)}
      />
      <Button variant="primary" label={m.publish} onClick={send} isLoading={posting} />
      {photoError ? <Banner status="error" title={m.photoInvalid} /> : <Result state={state} />}
    </VStack>
  );
}

const cityOptions = (Object.keys(messages.cities) as (keyof typeof messages.cities)[]).map((city) => ({
  value: city,
  label: messages.cities[city],
}));
const rankOptions = Object.entries(m.ranks).map(([level, label]) => ({ value: level, label }));
const typeOptions = (Object.keys(m.propertyTypes) as (keyof typeof m.propertyTypes)[]).map((type) => ({
  value: type,
  label: m.propertyTypes[type],
}));

/** Boost one of the company's posts: who sees it, the days and the budget. DateInput and the selectors hold their
 * values in state rather than in the form, so the boost is sent by hand. */
export function BoostForm({ companyId, posts }: { companyId: string; posts: { value: string; label: string }[] }) {
  const [postId, setPostId] = useState(posts[0]?.value ?? "");
  const [cities, setCities] = useState<string[]>([]);
  const [minLevel, setMinLevel] = useState("1");
  const [types, setTypes] = useState<string[]>([]);
  const [localities, setLocalities] = useState("");
  const [budget, setBudget] = useState("");
  const [startsOn, setStartsOn] = useState<ISODateString | undefined>();
  const [endsOn, setEndsOn] = useState<ISODateString | undefined>();
  const [state, boost, sending] = useActionState(createBoost.bind(null, companyId), { error: null });
  function send() {
    const form = new FormData();
    form.set("postId", postId);
    cities.forEach((city) => form.append("cities", city));
    form.set("minLevel", minLevel);
    types.forEach((type) => form.append("propertyTypes", type));
    form.set("localities", localities);
    form.set("budget", budget.replace(/[,\s]/g, ""));
    form.set("startsOn", startsOn ?? "");
    form.set("endsOn", endsOn ?? "");
    startTransition(() => boost(form));
  }
  return (
    <VStack gap={2}>
      <Selector label={m.boostPostLabel} options={posts} value={postId} onChange={setPostId} />
      <MultiSelector label={m.boostCitiesLabel} description={m.boostCitiesHint} options={cityOptions} value={cities} onChange={setCities} isOptional />
      <Selector label={m.boostRankLabel} options={rankOptions} value={minLevel} onChange={setMinLevel} />
      <MultiSelector label={m.boostTypesLabel} description={m.boostTypesHint} options={typeOptions} value={types} onChange={setTypes} isOptional />
      <TextInput label={m.boostLocalitiesLabel} value={localities} onChange={setLocalities} isOptional />
      <Text color="secondary">{m.boostAudienceHint}</Text>
      <TextInput label={m.boostBudgetLabel} description={m.boostPriceHint} value={budget} onChange={setBudget} />
      <HStack gap={2} wrap="wrap">
        <DateInput label={m.boostStartsLabel} value={startsOn} onChange={setStartsOn} format="system_date" />
        <DateInput label={m.boostEndsLabel} value={endsOn} onChange={setEndsOn} min={startsOn} format="system_date" />
      </HStack>
      <Button variant="primary" label={m.sendForReview} onClick={send} isLoading={sending} />
      <Result state={state} />
    </VStack>
  );
}
