"use client";

import { useActionState, useEffect, type ReactNode } from "react";
import { Banner } from "@astryxdesign/core/Banner";
import { useToast } from "@astryxdesign/core/Toast";
import { VStack } from "@astryxdesign/core/VStack";

/** What a form action reports back: what went wrong, what it did (a short pop-up), or a warning to keep on screen. */
export type ActionState = { error: string | null; done?: string; notice?: string };

/** Pops up what an action did ("Saved", "Project added") each time it says so, and calls `onDone` then. */
export function useDoneToast(state: ActionState, onDone?: () => void) {
  const toast = useToast();
  useEffect(() => {
    if (!state.done) return;
    toast({ body: state.done });
    onDone?.();
    // Every send returns a new state object, so a second "Saved" pops up again; toast and onDone need not re-run it.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [state]);
}

/** A form that runs an action, pops up what it did, and shows what went wrong, if anything, right under it. */
export function ActionForm({
  action,
  onDone,
  children,
}: {
  action: (previous: ActionState, form: FormData) => Promise<ActionState>;
  onDone?: () => void;
  children: ReactNode;
}) {
  const [state, formAction] = useActionState(action, { error: null });
  useDoneToast(state, onDone);
  return (
    <form action={formAction}>
      <VStack gap={2}>
        {children}
        {state.error ? <Banner status="error" title={state.error} /> : null}
        {state.notice ? <Banner status="warning" title={state.notice} /> : null}
      </VStack>
    </form>
  );
}
