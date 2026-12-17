import { defineTheme } from "@astryxdesign/core/theme";
import { neutralTheme } from "@astryxdesign/theme-neutral";

// The website's colours are the app's (app/lib/core/theme/app_theme.dart): ice-blue page and white cards by day, deep
// navy by night, navy and indigo accents. The admin panel and the company dashboard then look like ProCap, not grey.
// Light then dark in each pair.
export const procapTheme = defineTheme({
  name: "procap",
  extends: neutralTheme,
  color: { accent: ["#1A2E6A", "#B0C8F8"], neutralStyle: "cool" },
  tokens: {
    "--color-background-body": ["#E0ECFF", "#0A1A40"],
    "--color-background-surface": ["#FFFFFF", "#12245A"],
    "--color-background-card": ["#FFFFFF", "#12245A"],
    "--color-background-popover": ["#FFFFFF", "#1A2E6A"],
    "--color-border": ["#C3D4F6", "#2848A8"],
    "--color-border-emphasized": ["#7AA0EC", "#4070D8"],
    "--color-text-primary": ["#0A1A40", "#E0ECFF"],
    "--color-text-secondary": ["#3A4F8A", "#9DB8F0"],
  },
});
