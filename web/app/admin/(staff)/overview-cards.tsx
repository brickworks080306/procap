"use client";

import type { CardVariant } from "@astryxdesign/core/Card";
import { ClickableCard } from "@astryxdesign/core/ClickableCard";
import { Grid } from "@astryxdesign/core/Grid";
import { Heading } from "@astryxdesign/core/Heading";
import { HStack } from "@astryxdesign/core/HStack";
import { Icon } from "@astryxdesign/core/Icon";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../messages/en";
import type { StaffPage } from "./staff-access";
import { pageIcons } from "./staff-pages";
import type { QueuePage } from "./waiting-counts";

const m = messages.admin;

// Each page keeps one colour, on its card and its icon, so staff learn them at a glance.
const pageColors: Record<StaffPage, CardVariant & ("blue" | "purple" | "green" | "orange" | "teal" | "pink" | "red" | "cyan")> = {
  reports: "orange",
  approvals: "blue",
  courses: "cyan",
  visibility: "teal",
  verifications: "green",
  businesses: "purple",
  staff: "pink",
  growth: "cyan",
  experiments: "purple",
  heatmaps: "red",
  companies: "blue",
  export: "green",
};

/** One card per queue: how much waits, in large type, or "All clear" when nothing does. */
export function QueueCards({ waiting }: { waiting: Partial<Record<QueuePage, string>> }) {
  const queues = (Object.keys(waiting) as QueuePage[]).filter((page) => waiting[page] !== undefined);
  return (
    <Grid columns={{ minWidth: 240, repeat: "fit" }} gap={4}>
      {queues.map((page) => {
        const count = waiting[page] ?? "0";
        const clear = count === "0";
        return (
          <ClickableCard key={page} href={`/admin/${page}`} label={m[page]} variant={pageColors[page]} elevation="low" padding={5}>
            <VStack gap={3}>
              <HStack hAlign="between" vAlign="center">
                <Icon icon={pageIcons[page].outline} size="lg" color="primary" />
                {clear ? (
                  <HStack gap={1} vAlign="center">
                    <Icon icon="success" size="sm" color="success" />
                    <Text color="secondary">{m.allClearShort}</Text>
                  </HStack>
                ) : (
                  <HStack gap={1} vAlign="center">
                    <Icon icon="warning" size="sm" color="warning" />
                    <Text color="secondary">{m.waitingNow}</Text>
                  </HStack>
                )}
              </HStack>
              <Heading level={3} type="display-2">
                {count}
              </Heading>
              <VStack gap={0.5}>
                <Text weight="semibold">{m[page]}</Text>
                <Text color="secondary">{m.pageBlurbs[page]}</Text>
              </VStack>
            </VStack>
          </ClickableCard>
        );
      })}
    </Grid>
  );
}

/** The other pages this role opens, each with one line on what it is for. */
export function ToolCards({ pages }: { pages: readonly StaffPage[] }) {
  return (
    <Grid columns={{ minWidth: 260, repeat: "fill" }} gap={4}>
      {pages.map((page) => (
        <ClickableCard key={page} href={`/admin/${page}`} label={m[page]} elevation="low" padding={4}>
          <HStack gap={3} vAlign="center">
            <Icon icon={pageIcons[page].outline} size="lg" color={pageColors[page]} />
            <VStack gap={0.5}>
              <Text weight="semibold">{m[page]}</Text>
              <Text color="secondary">{m.pageBlurbs[page]}</Text>
            </VStack>
          </HStack>
        </ClickableCard>
      ))}
    </Grid>
  );
}
