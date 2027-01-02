"use client";

import NextLink from "next/link";
import { usePathname } from "next/navigation";
import { HStack } from "@astryxdesign/core/HStack";
import { Icon } from "@astryxdesign/core/Icon";
import { Link } from "@astryxdesign/core/Link";
import { Text } from "@astryxdesign/core/Text";
import { BuildingOffice2Icon } from "@heroicons/react/24/solid";
import { SideNav, SideNavItem, SideNavSection } from "@astryxdesign/core/SideNav";
import { messages } from "../../../messages/en";
import { ThemeSwitch } from "../../theme-root";
import { companyMenu, companyPageHref, companyPageIcons } from "./company-pages";

const m = messages.company;

/** The company's side menu, grouped by what the page is for. */
export function CompanyMenu({ companyId }: { companyId: string }) {
  const path = usePathname();
  return (
    <SideNav footer={<ThemeSwitch />}>
      {companyMenu.map((section) => (
        <SideNavSection key={section.title} title={m.menuSections[section.title]}>
          {section.pages.map((page) => {
            const href = companyPageHref(`/company/${companyId}`, page);
            return (
              <SideNavItem
                key={page}
                as={NextLink}
                href={href}
                label={m.pages[page]}
                icon={companyPageIcons[page].outline}
                selectedIcon={companyPageIcons[page].filled}
                isSelected={page === "overview" ? path === href : path.startsWith(href)}
              />
            );
          })}
        </SideNavSection>
      ))}
    </SideNav>
  );
}

/** The top bar's name, which always leads back to the dashboard. */
export function CompanyHomeLink() {
  return (
    <Link as={NextLink} href="/company" hasUnderline={false} tooltip={m.backToDashboard}>
      <HStack gap={2} vAlign="center">
        <Icon icon={BuildingOffice2Icon} size="md" color="accent" />
        <Text weight="bold">{m.title}</Text>
      </HStack>
    </Link>
  );
}
