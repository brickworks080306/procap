import { defineTheme } from "@astryxdesign/core/theme";
import { neutralTheme } from "@astryxdesign/theme-neutral";

// The website's colours follow the app's (app/lib/core/theme/app_theme.dart): ice-blue page, white cards and navy by
// day. By night the page is soft charcoal, not navy (a whole blue page looked heavy), and blue stays as the accent:
// buttons, the selected menu item and emphasised borders. Light then dark in each pair.
export const procapTheme = defineTheme({
  name: "procap",
  extends: neutralTheme,
  color: { accent: ["#1A2E6A", "#7AA0EC"], neutralStyle: "cool" },
  tokens: {
    "--color-background-body": ["#E0ECFF", "#14161B"],
    "--color-background-surface": ["#FFFFFF", "#1C1F26"],
    "--color-background-card": ["#FFFFFF", "#1C1F26"],
    "--color-background-popover": ["#FFFFFF", "#252932"],
    "--color-border": ["#C3D4F6", "#2E333D"],
    "--color-border-emphasized": ["#7AA0EC", "#4070D8"],
    "--color-text-primary": ["#0A1A40", "#ECEFF5"],
    "--color-text-secondary": ["#3A4F8A", "#A7B0C2"],
  },
});
