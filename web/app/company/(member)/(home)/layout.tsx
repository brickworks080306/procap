import { CompanyShell } from "../company-shell";

/** The company chooser and pages that belong to no one company: no side menu. */
export default function HomeLayout({ children }: { children: React.ReactNode }) {
  return <CompanyShell>{children}</CompanyShell>;
}
