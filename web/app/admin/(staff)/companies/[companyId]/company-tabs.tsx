"use client";

import NextLink from "next/link";
import { usePathname } from "next/navigation";
import { Tab, TabList } from "@astryxdesign/core/TabList";
import { messages } from "../../../../../messages/en";
import { companyMenu, companyPageHref } from "../../../../company/(member)/company-pages";

/** The company's pages as tabs, the same pages its own dashboard has. */
export function CompanyTabs({ companyId }: { companyId: string }) {
  const path = usePathname();
  const home = `/admin/companies/${companyId}`;
  const pages = companyMenu.flatMap((section) => section.pages);
  const open = pages.find((page) => page !== "overview" && path.startsWith(companyPageHref(home, page)));
  return (
    <TabList value={open ?? "overview"} onChange={() => {}} overflow="scroll" hasDivider>
      {pages.map((page) => (
        <Tab key={page} value={page} label={messages.company.pages[page]} as={NextLink} href={companyPageHref(home, page)} />
      ))}
    </TabList>
  );
}
