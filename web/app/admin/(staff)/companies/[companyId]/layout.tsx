import { Text } from "@astryxdesign/core/Text";
import { VStack } from "@astryxdesign/core/VStack";
import { notFound } from "next/navigation";
import { uuidPattern } from "../../../../../lib/supabase/server";
import { messages } from "../../../../../messages/en";
import { staffSession } from "../../staff-access";
import { CompanyTabs } from "./company-tabs";

/** One company's pages inside the admin panel, with tabs; admins see and change everything its owner can. */
export default async function AdminCompanyLayout({ children, params }: LayoutProps<"/admin/companies/[companyId]">) {
  const { companyId } = await params;
  if (!uuidPattern.test(companyId)) notFound();
  const { role } = await staffSession();
  if (role !== "admin") return <Text>{messages.admin.notAllowed}</Text>;
  return (
    <VStack gap={5}>
      <CompanyTabs companyId={companyId} />
      {children}
    </VStack>
  );
}
