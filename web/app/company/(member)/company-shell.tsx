import { AppShell } from "@astryxdesign/core/AppShell";
import { Skeleton } from "@astryxdesign/core/Skeleton";
import { TopNav } from "@astryxdesign/core/TopNav";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../messages/en";
import { signOut } from "./actions";
import { CompanyHomeLink } from "./company-menu";
import { PageContent } from "../../_components/page-content";
import { SubmitButton } from "../../_components/submit-button";

/** The frame of every company page: the name, which always leads back to the dashboard, and Sign out. */
export function CompanyShell({ sideNav, children }: { sideNav?: React.ReactNode; children: React.ReactNode }) {
  return (
    <AppShell
      height="auto"
      contentPadding={6}
      topNav={
        <TopNav
          heading={<CompanyHomeLink />}
          endContent={
            <form action={signOut}>
              <SubmitButton variant="ghost" label={messages.admin.signOut} />
            </form>
          }
        />
      }
      sideNav={sideNav}
    >
      <PageContent>{children}</PageContent>
    </AppShell>
  );
}

/** Shown while a company page loads its numbers. */
export function PageSkeleton() {
  return (
    <VStack gap={4}>
      <Skeleton width="100%" height={48} />
      <Skeleton width="100%" height={240} />
    </VStack>
  );
}
