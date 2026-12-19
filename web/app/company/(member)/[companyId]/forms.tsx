"use client";

import { startTransition, useActionState, useState } from "react";
import { Banner } from "@astryxdesign/core/Banner";
import { Button } from "@astryxdesign/core/Button";
import type { ISODateString } from "@astryxdesign/core/Calendar";
import { DateInput } from "@astryxdesign/core/DateInput";
import { FileInput } from "@astryxdesign/core/FileInput";
import { HStack } from "@astryxdesign/core/HStack";
import { Selector } from "@astryxdesign/core/Selector";
import { TextArea } from "@astryxdesign/core/TextArea";
import { TextInput } from "@astryxdesign/core/TextInput";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { ActionForm, useDoneToast } from "../../../_components/action-form";
import { addMember, addOffer, addProject, inviteAssociate, saveAbout, uploadLogo } from "../actions";
import { SubmitButton } from "../../../_components/submit-button";

const m = messages.company;

/** Save stays off until the text differs from what is saved; after saving, the page sends the new text as `about`. */
export function AboutForm({ companyId, about }: { companyId: string; about: string }) {
  const [text, setText] = useState(about);
  return (
    <ActionForm action={saveAbout.bind(null, companyId)}>
      <TextArea label={m.aboutLabel} htmlName="about" value={text} onChange={setText} rows={5} maxLength={2000} />
      <SubmitButton label={m.saveAbout} isDisabled={text.trim() === about.trim()} />
    </ActionForm>
  );
}

/** FileInput holds the chosen file in state rather than in the form, so the upload is sent by hand. */
export function LogoForm({ companyId }: { companyId: string }) {
  const [logo, setLogo] = useState<File | null>(null);
  const [state, upload, uploading] = useActionState(uploadLogo.bind(null, companyId), { error: null });
  useDoneToast(state, () => setLogo(null));
  function send() {
    if (!logo) return;
    const form = new FormData();
    form.set("logo", logo);
    startTransition(() => upload(form));
  }
  return (
    <VStack gap={2}>
      <FileInput
        label={m.logoLabel}
        accept="image/jpeg,image/png"
        maxSize={512 * 1024}
        value={logo}
        onChange={(files) => setLogo(Array.isArray(files) ? (files[0] ?? null) : files)}
      />
      <Button label={m.uploadLogo} onClick={send} isLoading={uploading} />
      {state.error ? <Banner status="error" title={state.error} /> : null}
    </VStack>
  );
}

export function AddProjectForm({ companyId }: { companyId: string }) {
  const [name, setName] = useState("");
  const [locality, setLocality] = useState("");
  // The boxes empty once the project is added, so a second press can't add it again.
  function clear() {
    setName("");
    setLocality("");
  }
  return (
    <ActionForm action={addProject.bind(null, companyId)} onDone={clear}>
      <TextInput label={m.projectNameLabel} htmlName="name" value={name} onChange={setName} />
      <TextInput label={m.projectLocalityLabel} htmlName="locality" value={locality} onChange={setLocality} isOptional />
      <SubmitButton label={m.addProject} isDisabled={name.trim() === ""} />
    </ActionForm>
  );
}

export function AddMemberForm({ companyId }: { companyId: string }) {
  const [shareCode, setShareCode] = useState("");
  return (
    <ActionForm action={addMember.bind(null, companyId)}>
      <TextInput label={m.shareCodeLabel} htmlName="shareCode" value={shareCode} onChange={setShareCode} />
      <HStack gap={2}>
        {(Object.keys(m.roles) as (keyof typeof m.roles)[]).map((role) => (
          <SubmitButton key={role} name="role" value={role} label={`${m.addMember}: ${m.roles[role]}`} />
        ))}
      </HStack>
    </ActionForm>
  );
}

export function InviteAssociateForm({ companyId }: { companyId: string }) {
  const [shareCode, setShareCode] = useState("");
  return (
    <ActionForm action={inviteAssociate.bind(null, companyId)} onDone={() => setShareCode("")}>
      <TextInput label={m.shareCodeLabel} htmlName="shareCode" value={shareCode} onChange={setShareCode} />
      <SubmitButton label={m.inviteAssociate} isDisabled={shareCode.trim() === ""} />
    </ActionForm>
  );
}

const offerKindOptions = (Object.keys(m.offerKinds) as (keyof typeof m.offerKinds)[]).map((kind) => ({
  value: kind,
  label: m.offerKinds[kind],
}));

/** DateInput holds its date in state rather than in the form, so the offer is sent by hand. */
export function AddOfferForm({ companyId }: { companyId: string }) {
  const [title, setTitle] = useState("");
  const [kind, setKind] = useState<string>("incentive");
  const [details, setDetails] = useState("");
  const [startsOn, setStartsOn] = useState<ISODateString | undefined>();
  const [endsOn, setEndsOn] = useState<ISODateString | undefined>();
  const [state, post, posting] = useActionState(addOffer.bind(null, companyId), { error: null });
  useDoneToast(state);
  function send() {
    const form = new FormData();
    form.set("title", title);
    form.set("kind", kind);
    form.set("details", details);
    form.set("startsOn", startsOn ?? "");
    form.set("endsOn", endsOn ?? "");
    startTransition(() => post(form));
  }
  return (
    <VStack gap={2}>
      <TextInput label={m.offerTitleLabel} value={title} onChange={setTitle} />
      <Selector label={m.offerKindLabel} options={offerKindOptions} value={kind} onChange={setKind} />
      <TextArea label={m.offerDetailsLabel} value={details} onChange={setDetails} rows={3} maxLength={2000} />
      <HStack gap={2} wrap="wrap">
        <DateInput label={m.offerStartsLabel} value={startsOn} onChange={setStartsOn} format="system_date" />
        <DateInput label={m.offerEndsLabel} value={endsOn} onChange={setEndsOn} min={startsOn} format="system_date" />
      </HStack>
      <Button label={m.addOffer} onClick={send} isLoading={posting} />
      {state.error ? <Banner status="error" title={state.error} /> : null}
    </VStack>
  );
}
