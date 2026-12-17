"use client";

import { Card, type CardVariant } from "@astryxdesign/core/Card";
import { ClickableCard } from "@astryxdesign/core/ClickableCard";
import { ProgressBar } from "@astryxdesign/core/ProgressBar";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { Icon } from "@astryxdesign/core/Icon";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import {
  BriefcaseIcon,
  BuildingOffice2Icon,
  CheckCircleIcon,
  EyeIcon,
  GiftIcon,
  HandRaisedIcon,
  MegaphoneIcon,
  PaperAirplaneIcon,
  UsersIcon,
} from "@heroicons/react/24/solid";
import type { ReactNode } from "react";
import { messages } from "../../../messages/en";

// Icons are named here, in the browser-side file, because a server page cannot hand a component to one.
const icons = {
  followers: UsersIcon,
  views: EyeIcon,
  leads: HandRaisedIcon,
  requests: PaperAirplaneIcon,
  hire: BriefcaseIcon,
  advertise: MegaphoneIcon,
  offer: GiftIcon,
  project: BuildingOffice2Icon,
};
type IconKey = keyof typeof icons;
const numbers = new Intl.NumberFormat("en-IN");

/** One coloured number tile on the overview: a big figure, its name, and a line saying what it counts. */
export function StatCard(props: { variant: CardVariant; icon: IconKey; value: number; label: string; hint: string; children?: ReactNode }) {
  return (
    <Card variant={props.variant} elevation="low" padding={5}>
      <VStack gap={2}>
        <HStack gap={2} vAlign="center">
          <Icon icon={icons[props.icon]} size="md" />
          <Text weight="semibold">{props.label}</Text>
        </HStack>
        <Heading level={3} type="display-2">
          {numbers.format(props.value)}
        </Heading>
        <Text size="sm" color="secondary">
          {props.hint}
        </Text>
        {props.children}
      </VStack>
    </Card>
  );
}

type Step = { label: string; isDone: boolean; href: string };

/** "Get your company ready": how many steps are done, then each step. */
export function ReadySteps({ steps }: { steps: Step[] }) {
  const done = steps.filter((step) => step.isDone).length;
  return (
    <>
      <ProgressBar
        value={done}
        max={steps.length}
        label={messages.company.gettingStarted}
        isLabelHidden
        hasValueLabel
        formatValueLabel={(value, max) => `${value} / ${max} ${messages.company.stepsDone}`}
        variant="success"
      />
      {steps.map((step) => (
        <ReadyStep key={step.label} {...step} />
      ))}
    </>
  );
}

/** A step: a tick when done, otherwise a link to where it is done. */
function ReadyStep({ label, isDone, href }: Step) {
  if (isDone) {
    return (
      <HStack gap={2} vAlign="center">
        <Icon icon={CheckCircleIcon} size="md" color="success" />
        <Text color="secondary">
          {label} · {messages.company.stepDone}
        </Text>
      </HStack>
    );
  }
  return (
    <ClickableCard href={href} label={label} padding={3} variant="muted">
      <Text weight="semibold">{label} →</Text>
    </ClickableCard>
  );
}

/** A big shortcut to one of the company's main jobs. */
export function ActionCard({ href, icon, label, hint }: { href: string; icon: IconKey; label: string; hint: string }) {
  return (
    <ClickableCard href={href} label={label} padding={5} elevation="med">
      <VStack gap={2}>
        <Icon icon={icons[icon]} size="lg" color="accent" />
        <Text weight="bold">{label}</Text>
        <Text size="sm" color="secondary">
          {hint}
        </Text>
      </VStack>
    </ClickableCard>
  );
}
