"use client";

import NextLink from "next/link";
import { usePathname } from "next/navigation";
import { Link } from "@astryxdesign/core/Link";
import { Tab, TabList } from "@astryxdesign/core/TabList";
import { VStack } from "@astryxdesign/core/VStack";
import { messages } from "../../../../../messages/en";
import { companyMenu, companyPageHref } from "../../../../company/(member)/company-pages";

/** A link back to all companies, and the company's pages as tabs: the same pages its own dashboard has. */
export function CompanyTabs({ companyId }: { companyId: string }) {
  const path = usePathname();
  const home = `/admin/companies/${companyId}`;
  const pages = companyMenu.flatMap((section) => section.pages);
  const open = pages.find((page) => page !== "overview" && path.startsWith(companyPageHref(home, page)));
  return (
    <VStack gap={4}>
      <Link as={NextLink} href="/admin/companies">
        {messages.admin.backToCompanies}
      </Link>
      <TabList value={open ?? "overview"} onChange={() => {}} overflow="scroll" hasDivider>
        {pages.map((page) => (
          <Tab key={page} value={page} label={messages.company.pages[page]} as={NextLink} href={companyPageHref(home, page)} />
        ))}
      </TabList>
    </VStack>
  );
}
