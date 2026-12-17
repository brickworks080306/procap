import { ReticleDev } from './reticle-dev';
import type { Metadata } from "next";
import { messages } from "../messages/en";
import "./globals.css";
import { ThemeRoot } from "./theme-root";

export const metadata: Metadata = {
  title: messages.appName,
  description: messages.appDescription,
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en">
      <body>{process.env.NODE_ENV === 'development' ? <ReticleDev /> : null}
        <ThemeRoot>{children}</ThemeRoot>
      </body>
    </html>
  );
}
