"use client";

import NextLink from "next/link";
import { usePathname } from "next/navigation";
import { Badge } from "@astryxdesign/core/Badge";
import { SideNav, SideNavItem, SideNavSection } from "@astryxdesign/core/SideNav";
import { messages } from "../../../messages/en";
import { ThemeSwitch } from "../../theme-root";
import type { StaffPage } from "./staff-access";
import { menuSections, pageIcons } from "./staff-pages";
import type { QueuePage } from "./waiting-counts";

const m = messages.admin;

/** The side menu: Overview, then the pages this role opens, grouped by kind of work. A queue with work waiting shows
 * how much on a badge. */
export function StaffMenu({ pages, waiting }: { pages: readonly StaffPage[]; waiting: Partial<Record<QueuePage, string>> }) {
  const path = usePathname();
  return (
    <SideNav footer={<ThemeSwitch />}>
      <SideNavSection title={m.overview} isHeaderHidden>
        <SideNavItem
          as={NextLink}
          href="/admin"
          label={m.overview}
          icon={pageIcons.overview.outline}
          selectedIcon={pageIcons.overview.filled}
          isSelected={path === "/admin"}
        />
      </SideNavSection>
      {menuSections.map((section) => {
        const shown = section.pages.filter((page) => pages.includes(page));
        if (shown.length === 0) return null;
        return (
          <SideNavSection key={section.title} title={m.menuSections[section.title]}>
            {shown.map((page) => {
              const count = waiting[page as QueuePage];
              return (
                <SideNavItem
                  key={page}
                  as={NextLink}
                  href={`/admin/${page}`}
                  label={m[page]}
                  icon={pageIcons[page].outline}
                  selectedIcon={pageIcons[page].filled}
                  isSelected={path.startsWith(`/admin/${page}`)}
                  endContent={count && count !== "0" ? <Badge variant="warning" label={count} /> : undefined}
                />
              );
            })}
          </SideNavSection>
        );
      })}
    </SideNav>
  );
}
