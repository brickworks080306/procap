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
  sendCode,
  signInWithGoogle,
  signInWithPassword,
  verifyCode,
  type PasswordState,
  type SignInDestination,
  type SignInState,
} from "./actions";

const m = messages.admin;
const start: SignInState = { phone: null, error: null };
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

/** Username, phone or email and the password, like the app; or a code by SMS; or Google. Then opens [destination]. */
export function SignInForm({
  destination,
}: {
  destination: SignInDestination;
}) {
  const [withCode, setWithCode] = useState(false);
  const googleReturn = googleReturnMessages[useSyncExternalStore(onHashChange, currentHash, () => "")] ?? null;
  return (
    <VStack gap={4} hAlign="stretch">
      {withCode ? (
        <PhoneSteps destination={destination} googleReturn={googleReturn} />
      ) : (
        <PasswordStep destination={destination} googleReturn={googleReturn} />
      )}
      <Button
        variant="ghost"
        size="lg"
        label={withCode ? m.usePassword : m.useCode}
        onClick={() => setWithCode(!withCode)}
      />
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
      </VStack>
    </form>
  );
}

/** Phone number, then the code from the SMS: the same two steps as the app's code log-in. */
function PhoneSteps({
  destination,
  googleReturn,
}: {
  destination: SignInDestination;
  googleReturn: string | null;
}) {
  const [sent, sendCodeAction, sending] = useActionState(sendCode, start);
  const [phoneInput, setPhoneInput] = useState("");
  if (sent.phone) return <CodeStep sent={sent} destination={destination} />;
  return (
    <form action={sendCodeAction}>
      <VStack gap={4} hAlign="stretch">
        {sent.error || googleReturn ? (
          <Banner status="error" title={sent.error ?? googleReturn ?? ""} />
        ) : null}
        <TextInput
          label={m.phoneLabel}
          htmlName="phone"
          type="tel"
          autoComplete="tel-national"
          value={phoneInput}
          onChange={setPhoneInput}
          size="lg"
        />
        <Button
          type="submit"
          variant="primary"
          size="lg"
          label={m.sendCode}
          isLoading={sending}
        />
      </VStack>
    </form>
  );
}

function CodeStep({
  sent,
  destination,
}: {
  sent: SignInState;
  destination: SignInDestination;
}) {
  const [verified, verifyAction, verifying] = useActionState(
    verifyCode.bind(null, destination),
    sent,
  );
  const [code, setCode] = useState("");
  return (
    <form action={verifyAction}>
      <VStack gap={4} hAlign="stretch">
        {verified.error ? (
          <Banner status="error" title={verified.error} />
        ) : null}
        <Text color="secondary">
          {m.codeSentTo} {sent.phone}
        </Text>
        <TextInput
          label={m.codeLabel}
          htmlName="code"
          inputMode="numeric"
          autoComplete="one-time-code"
          value={code}
          onChange={setCode}
          size="lg"
        />
        <Button
          type="submit"
          variant="primary"
          size="lg"
          label={m.signIn}
          isLoading={verifying}
        />
      </VStack>
    </form>
  );
}
