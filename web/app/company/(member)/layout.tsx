import { Suspense } from "react";
import { signedInClient } from "../../../lib/supabase/server";
import { PageSkeleton } from "./company-shell";

/** Every company page needs a signed-in person; each page decides what they may see. */
export default function CompanyLayout({ children }: LayoutProps<"/company">) {
  return (
    <Suspense fallback={<PageSkeleton />}>
      <SignedIn>{children}</SignedIn>
    </Suspense>
  );
}

async function SignedIn({ children }: { children: React.ReactNode }) {
  await signedInClient("/company/login");
  return children;
}
