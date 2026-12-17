"use client";

import { createContext, useContext, useSyncExternalStore } from "react";
import { Icon } from "@astryxdesign/core/Icon";
import { SegmentedControl, SegmentedControlItem } from "@astryxdesign/core/SegmentedControl";
import { Theme } from "@astryxdesign/core/theme";
import { ComputerDesktopIcon, MoonIcon, SunIcon } from "@heroicons/react/24/outline";
import { defaultThemeSlug, themes } from "../astryx-themes";
import { messages } from "../messages/en";

type Mode = "light" | "dark" | "system";
const storageKey = "procap-theme";
const changed = "procap-theme-changed";

// The person's choice lives in this browser only; until they choose, the page follows the device ("system").
function readMode(): Mode {
  const saved = window.localStorage.getItem(storageKey);
  return saved === "light" || saved === "dark" ? saved : "system";
}

function subscribe(onChange: () => void) {
  window.addEventListener("storage", onChange);
  window.addEventListener(changed, onChange);
  return () => {
    window.removeEventListener("storage", onChange);
    window.removeEventListener(changed, onChange);
  };
}

function saveMode(mode: Mode) {
  if (mode === "system") window.localStorage.removeItem(storageKey);
  else window.localStorage.setItem(storageKey, mode);
  window.dispatchEvent(new Event(changed));
}

const ModeContext = createContext<Mode>("system");

/** The site's theme, in the mode the person picked or the device's. */
export function ThemeRoot({ children }: { children: React.ReactNode }) {
  const mode = useSyncExternalStore(subscribe, readMode, () => "system" as const);
  return (
    <Theme theme={themes[defaultThemeSlug]} mode={mode}>
      <ModeContext.Provider value={mode}>{children}</ModeContext.Provider>
    </Theme>
  );
}

const m = messages.themeSwitch;

/** Light, dark, or follow the device, as in the app's settings. */
export function ThemeSwitch() {
  const mode = useContext(ModeContext);
  return (
    <SegmentedControl label={m.label} value={mode} onChange={(value) => saveMode(value as Mode)} size="sm">
      <SegmentedControlItem value="light" label={m.light} icon={<Icon icon={SunIcon} size="sm" />} />
      <SegmentedControlItem value="dark" label={m.dark} icon={<Icon icon={MoonIcon} size="sm" />} />
      <SegmentedControlItem value="system" label={m.auto} icon={<Icon icon={ComputerDesktopIcon} size="sm" />} />
    </SegmentedControl>
  );
}
