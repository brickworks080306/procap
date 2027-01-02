import { VStack } from "@astryxdesign/core/VStack";

/** A page inside the frame, kept as wide as the screen leaves it: a wide table then scrolls sideways by itself instead
 * of pushing the whole page past the edge. */
export function PageContent({ children }: { children: React.ReactNode }) {
  return <VStack style={{ contain: "inline-size" }}>{children}</VStack>;
}
