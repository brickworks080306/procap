import type { ComponentType, SVGProps } from "react";
import {
  BriefcaseIcon,
  BuildingStorefrontIcon,
  ChartBarIcon,
  GiftIcon,
  HomeIcon,
  IdentificationIcon,
  MegaphoneIcon,
  PaperAirplaneIcon,
  UserGroupIcon,
} from "@heroicons/react/24/outline";
import {
  BriefcaseIcon as BriefcaseSolid,
  BuildingStorefrontIcon as BuildingStorefrontSolid,
  ChartBarIcon as ChartBarSolid,
  GiftIcon as GiftSolid,
  HomeIcon as HomeSolid,
  IdentificationIcon as IdentificationSolid,
  MegaphoneIcon as MegaphoneSolid,
  PaperAirplaneIcon as PaperAirplaneSolid,
  UserGroupIcon as UserGroupSolid,
} from "@heroicons/react/24/solid";

export type CompanyPage = "overview" | "profile" | "offers" | "team" | "associates" | "recruit" | "requests" | "ads" | "insights";

type HeroIcon = ComponentType<SVGProps<SVGSVGElement>>;

/** Each page's icon, outline in the menu and filled when it is the open page. */
export const companyPageIcons: Record<CompanyPage, { outline: HeroIcon; filled: HeroIcon }> = {
  overview: { outline: HomeIcon, filled: HomeSolid },
  profile: { outline: BuildingStorefrontIcon, filled: BuildingStorefrontSolid },
  offers: { outline: GiftIcon, filled: GiftSolid },
  team: { outline: UserGroupIcon, filled: UserGroupSolid },
  associates: { outline: IdentificationIcon, filled: IdentificationSolid },
  recruit: { outline: BriefcaseIcon, filled: BriefcaseSolid },
  requests: { outline: PaperAirplaneIcon, filled: PaperAirplaneSolid },
  ads: { outline: MegaphoneIcon, filled: MegaphoneSolid },
  insights: { outline: ChartBarIcon, filled: ChartBarSolid },
};

/** The side menu's groups. */
export const companyMenu = [
  { title: "company", pages: ["overview", "profile", "offers", "team", "associates"] },
  { title: "grow", pages: ["recruit", "requests", "ads"] },
  { title: "market", pages: ["insights"] },
] as const satisfies readonly { title: string; pages: readonly CompanyPage[] }[];

/** A company page's address under [home]: `/company/<id>` in the company dashboard, `/admin/companies/<id>` in the
 * admin panel, which shows the same pages. */
export function companyPageHref(home: string, page: CompanyPage) {
  return page === "overview" ? home : `${home}/${page}`;
}

/** A company page's props. The admin panel passes [base] so the page's links stay inside the admin panel. */
export type CompanyPageProps<Props> = Props & { base?: string };
