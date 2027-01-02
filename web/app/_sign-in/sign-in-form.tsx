"use client";

import { useActionState, useState, useSyncExternalStore } from "react";
import { Banner } from "@astryxdesign/core/Banner";
import { Button } from "@astryxdesign/core/Button";
import { Divider } from "@astryxdesign/core/Divider";
import { Text } from "@astryxdesign/core/Text";
import { TextInput } from "@astryxdesign/core/TextInput";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../messages/en";
import {
  signInWithGoogle,
  signInWithPassword,
  type PasswordState,
  type SignInDestination,
} from "./actions";

const m = messages.admin;
const passwordStart: PasswordState = { error: null };

const onHashChange = (changed: () => void) => {
  window.addEventListener("hashchange", changed);
  return () => window.removeEventListener("hashchange", changed);
};
const currentHash = () => window.location.hash.slice(1);

/** Why Google sent the person back to this page (set by /auth/callback after the "#"). */
const googleReturnMessages: Record<string, string> = {
  "google-no-account": m.googleNoAccount,
  "too-many-tries": m.tooManyTries,
  failed: m.failed,
};

/** Username, phone or email and the password, like the app, or Google; no sign-in by code (ADR 0024). Then opens
 * [destination]. */
export function SignInForm({
  destination,
}: {
  destination: SignInDestination;
}) {
  const googleReturn = googleReturnMessages[useSyncExternalStore(onHashChange, currentHash, () => "")] ?? null;
  return (
    <VStack gap={4} hAlign="stretch">
      <PasswordStep destination={destination} googleReturn={googleReturn} />
      <Divider label={m.or} />
      <form action={signInWithGoogle.bind(null, destination)}>
        <VStack hAlign="stretch">
          <Button
            type="submit"
            variant="secondary"
            size="lg"
            label={m.continueWithGoogle}
          />
        </VStack>
      </form>
    </VStack>
  );
}

function PasswordStep({
  destination,
  googleReturn,
}: {
  destination: SignInDestination;
  googleReturn: string | null;
}) {
  const [state, signInAction, signingIn] = useActionState(
    signInWithPassword.bind(null, destination),
    passwordStart,
  );
  const [identifier, setIdentifier] = useState("");
  const [password, setPassword] = useState("");
  const error = state.error ?? googleReturn;
  return (
    <form action={signInAction}>
      <VStack gap={4} hAlign="stretch">
        {error ? <Banner status="error" title={error} /> : null}
        <TextInput
          label={m.identifierLabel}
          htmlName="identifier"
          autoComplete="username"
          value={identifier}
          onChange={setIdentifier}
          size="lg"
        />
        <TextInput
          label={m.passwordLabel}
          htmlName="password"
          type="password"
          autoComplete="current-password"
          value={password}
          onChange={setPassword}
          size="lg"
        />
        <Button
          type="submit"
          variant="primary"
          size="lg"
          label={m.signIn}
          isLoading={signingIn}
        />
        <Text color="secondary">{m.forgotPassword}</Text>
      </VStack>
    </form>
  );
}
