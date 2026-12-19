"use client";

import { useFormStatus } from "react-dom";
import { Button, type ButtonProps } from "@astryxdesign/core/Button";

/** A form's send button: shows a spinner and can't be pressed again while the form is being sent. */
export function SubmitButton(props: Omit<ButtonProps, "type" | "isLoading">) {
  const { pending } = useFormStatus();
  return <Button {...props} type="submit" isLoading={pending} isDisabled={pending || props.isDisabled} />;
}
