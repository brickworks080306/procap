import { Suspense } from "react";
import { Banner } from "@astryxdesign/core/Banner";
import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../messages/en";
import { companyAccess } from "../company-access";
import { CompanyMenu } from "../company-menu";
import { CompanyShell, PageSkeleton } from "../company-shell";

/** One company's pages, with its side menu. Someone not on its staff sees why, and no menu. */
export default function CompanyAreaLayout({ children, params }: LayoutProps<"/company/[companyId]">) {
  return (
    <Suspense
      fallback={
        <CompanyShell>
          <PageSkeleton />
        </CompanyShell>
      }
    >
      <CompanyArea params={params}>{children}</CompanyArea>
    </Suspense>
  );
}

async function CompanyArea({ children, params }: { children: React.ReactNode; params: Promise<{ companyId: string }> }) {
  const { companyId } = await params;
  const access = await companyAccess(companyId);
  if (!access) {
    return (
      <CompanyShell>
        <Text>{messages.company.notMember}</Text>
      </CompanyShell>
    );
  }
  return (
    <CompanyShell sideNav={<CompanyMenu companyId={companyId} />}>
      {access.asAdmin ? (
        <VStack gap={4}>
          <Banner status="info" title={messages.company.viewingAsAdmin} />
          {children}
        </VStack>
      ) : (
        children
      )}
    </CompanyShell>
  );
}
