import { Suspense } from "react";
import { Text } from "@astryxdesign/core/Text";
import { redirect } from "next/navigation";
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
        <Text>{messages.company.notThisCompany}</Text>
      </CompanyShell>
    );
  }
  // ProCap admins manage companies from the admin panel, not from the company's own dashboard.
  if (access.asAdmin) redirect(`/admin/companies/${companyId}`);
  return <CompanyShell sideNav={<CompanyMenu companyId={companyId} />}>{children}</CompanyShell>;
}
