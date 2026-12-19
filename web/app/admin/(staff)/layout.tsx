import { Suspense } from "react";
import { AppShell } from "@astryxdesign/core/AppShell";
import { Banner } from "@astryxdesign/core/Banner";
import { HStack } from "@astryxdesign/core/HStack";
import { Skeleton } from "@astryxdesign/core/Skeleton";
import { Text } from "@astryxdesign/core/Text";
import { TopNav } from "@astryxdesign/core/TopNav";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../messages/en";
import { ThemeSwitch } from "../../theme-root";
import { signOut } from "./actions";
import { pagesFor, staffSession } from "./staff-access";
import { StaffMenu } from "./staff-menu";
import { waitingCounts } from "./waiting-counts";
import { SubmitButton } from "../../_components/submit-button";

const m = messages.admin;

export default function StaffLayout({ children }: LayoutProps<"/admin">) {
  return (
    <Suspense fallback={<PageSkeleton />}>
      <StaffShell>{children}</StaffShell>
    </Suspense>
  );
}

async function StaffShell({ children }: { children: React.ReactNode }) {
  const { role } = await staffSession();
  const waiting = role ? await waitingCounts() : {};
  const signOutButton = (
    <HStack gap={3} vAlign="center">
      <ThemeSwitch />
      <form action={signOut}>
        <SubmitButton variant="ghost" label={m.signOut} />
      </form>
    </HStack>
  );
  return (
    <AppShell
      height="auto"
      contentPadding={6}
      topNav={
        <TopNav
          heading={
            <HStack gap={2} vAlign="center">
              <Text weight="bold">{m.title}</Text>
              {role ? <Text color="secondary">· {m.roles[role]}</Text> : null}
            </HStack>
          }
          endContent={signOutButton}
        />
      }
      sideNav={role ? <StaffMenu pages={pagesFor[role]} waiting={waiting} /> : undefined}
    >
      {role ? children : <Banner status="warning" title={m.notStaff} />}
    </AppShell>
  );
}

function PageSkeleton() {
  return (
    <VStack gap={4}>
      <Skeleton width="100%" height={48} />
      <Skeleton width="100%" height={240} />
    </VStack>
  );
}
