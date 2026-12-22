import type { ComponentType, SVGProps } from "react";
import {
  AcademicCapIcon,
  AdjustmentsHorizontalIcon,
  ArrowDownTrayIcon,
  ArrowTrendingUpIcon,
  BeakerIcon,
  BuildingOffice2Icon,
  BuildingStorefrontIcon,
  CursorArrowRaysIcon,
  FlagIcon,
  HomeIcon,
  MegaphoneIcon,
  ShieldCheckIcon,
  UserGroupIcon,
} from "@heroicons/react/24/outline";
import {
  AcademicCapIcon as AcademicCapSolid,
  AdjustmentsHorizontalIcon as AdjustmentsHorizontalSolid,
  ArrowDownTrayIcon as ArrowDownTraySolid,
  ArrowTrendingUpIcon as ArrowTrendingUpSolid,
  BeakerIcon as BeakerSolid,
  BuildingOffice2Icon as BuildingOffice2Solid,
  BuildingStorefrontIcon as BuildingStorefrontSolid,
  CursorArrowRaysIcon as CursorArrowRaysSolid,
  FlagIcon as FlagSolid,
  HomeIcon as HomeSolid,
  MegaphoneIcon as MegaphoneSolid,
  ShieldCheckIcon as ShieldCheckSolid,
  UserGroupIcon as UserGroupSolid,
} from "@heroicons/react/24/solid";
import type { StaffPage } from "./staff-access";

type HeroIcon = ComponentType<SVGProps<SVGSVGElement>>;

/** Each page's icon, outline in the menu and filled when it is the open page. */
export const pageIcons: Record<
  StaffPage | "overview",
  { outline: HeroIcon; filled: HeroIcon }
> = {
  overview: { outline: HomeIcon, filled: HomeSolid },
  reports: { outline: FlagIcon, filled: FlagSolid },
  approvals: { outline: MegaphoneIcon, filled: MegaphoneSolid },
  courses: { outline: AcademicCapIcon, filled: AcademicCapSolid },
  verifications: { outline: ShieldCheckIcon, filled: ShieldCheckSolid },
  businesses: {
    outline: BuildingStorefrontIcon,
    filled: BuildingStorefrontSolid,
  },
  visibility: {
    outline: AdjustmentsHorizontalIcon,
    filled: AdjustmentsHorizontalSolid,
  },
  growth: { outline: ArrowTrendingUpIcon, filled: ArrowTrendingUpSolid },
  experiments: { outline: BeakerIcon, filled: BeakerSolid },
  heatmaps: { outline: CursorArrowRaysIcon, filled: CursorArrowRaysSolid },
  staff: { outline: UserGroupIcon, filled: UserGroupSolid },
  companies: { outline: BuildingOffice2Icon, filled: BuildingOffice2Solid },
  export: { outline: ArrowDownTrayIcon, filled: ArrowDownTraySolid },
};

/** The menu's groups, by the kind of work. A role sees a group only if it opens one of its pages. */
export const menuSections = [
  {
    title: "review",
    pages: ["reports", "approvals", "courses", "verifications", "businesses"],
  },
  { title: "reach", pages: ["visibility"] },
  { title: "insights", pages: ["growth", "experiments", "heatmaps"] },
  { title: "manage", pages: ["staff", "companies", "export"] },
] as const satisfies readonly { title: string; pages: readonly StaffPage[] }[];
