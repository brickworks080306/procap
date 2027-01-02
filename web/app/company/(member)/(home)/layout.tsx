import { VStack } from "@astryxdesign/core/VStack";
import { ThemeSwitch } from "../../../theme-root";
import { CompanyShell } from "../company-shell";

/** The company chooser and pages that belong to no one company: no side menu. */
export default function HomeLayout({ children }: { children: React.ReactNode }) {
  return (
    <CompanyShell>
      <VStack gap={8}>
        {children}
        {/* On a company's own pages this switch sits in the side menu, which these pages don't have. */}
        <ThemeSwitch />
      </VStack>
    </CompanyShell>
  );
}
