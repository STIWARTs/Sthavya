export type AdminThemeChoice =
  | "petrol"
  | "gateway"
  | "monsoon"
  | "jamun"
  | "midnight"
  | "dhokra"
  | "contrast"
  | "system";

export type ResolvedAdminTheme = Exclude<AdminThemeChoice, "system">;

export interface AdminThemeOption {
  id: AdminThemeChoice;
  label: string;
  description: string;
  dotA: string;
  dotB: string;
  preview: {
    sidebar: string;
    bg: string;
    card: string;
    primary: string;
    border: string;
  };
}

export const ADMIN_THEME_STORAGE_KEY = "sthavya-admin-theme";

export const ADMIN_THEMES: AdminThemeOption[] = [
  {
    id: "petrol",
    label: "Petrol",
    description: "Calm default for daily work",
    dotA: "#0F5F6E",
    dotB: "#F5B301",
    preview: {
      sidebar: "#FFFFFF",
      bg: "#F4F7F7",
      card: "#FFFFFF",
      primary: "#0F5F6E",
      border: "#D8E2E3",
    },
  },
  {
    id: "gateway",
    label: "Gateway",
    description: "Navy and yellow",
    dotA: "#1F2F7A",
    dotB: "#F5B800",
    preview: {
      sidebar: "#0E1A45",
      bg: "#F3F5FA",
      card: "#FFFFFF",
      primary: "#1F2F7A",
      border: "#DBDFEC",
    },
  },
  {
    id: "monsoon",
    label: "Monsoon",
    description: "Deep leaf green",
    dotA: "#256B3A",
    dotB: "#F2A900",
    preview: {
      sidebar: "#123524",
      bg: "#F3F7F2",
      card: "#FFFFFF",
      primary: "#256B3A",
      border: "#D6E0D4",
    },
  },
  {
    id: "jamun",
    label: "Jamun",
    description: "Rich plum with marigold",
    dotA: "#6B2D7B",
    dotB: "#F2A900",
    preview: {
      sidebar: "#2A1231",
      bg: "#F8F5F9",
      card: "#FFFFFF",
      primary: "#6B2D7B",
      border: "#E3D9E6",
    },
  },
  {
    id: "midnight",
    label: "Midnight",
    description: "Cool dark for night shifts",
    dotA: "#62C6D6",
    dotB: "#F5B301",
    preview: {
      sidebar: "#0A0F11",
      bg: "#0C1214",
      card: "#141D20",
      primary: "#62C6D6",
      border: "#27373C",
    },
  },
  {
    id: "dhokra",
    label: "Dhokra",
    description: "Warm brass dark",
    dotA: "#D9A441",
    dotB: "#FF8A5B",
    preview: {
      sidebar: "#100D09",
      bg: "#15110D",
      card: "#1F1A14",
      primary: "#D9A441",
      border: "#3A3126",
    },
  },
  {
    id: "contrast",
    label: "High contrast",
    description: "Maximum readability",
    dotA: "#0039A6",
    dotB: "#FFC400",
    preview: {
      sidebar: "#000000",
      bg: "#FFFFFF",
      card: "#FFFFFF",
      primary: "#0039A6",
      border: "#595959",
    },
  },
  {
    id: "system",
    label: "System",
    description: "Follows your device",
    dotA: "#0F5F6E",
    dotB: "#0C1214",
    preview: {
      sidebar: "#FFFFFF",
      bg: "#0C1214",
      card: "#141D20",
      primary: "#62C6D6",
      border: "#D8E2E3",
    },
  },
];

const VALID_THEME_IDS = new Set<string>(ADMIN_THEMES.map((t) => t.id));

export function readStoredAdminTheme(): AdminThemeChoice {
  try {
    const raw = window.localStorage.getItem(ADMIN_THEME_STORAGE_KEY);
    if (raw && VALID_THEME_IDS.has(raw)) {
      return raw as AdminThemeChoice;
    }
  } catch {
    // Ignore storage errors
  }
  return "gateway";
}

export function writeStoredAdminTheme(choice: AdminThemeChoice): void {
  try {
    window.localStorage.setItem(ADMIN_THEME_STORAGE_KEY, choice);
  } catch {
    // Ignore storage errors
  }
}

export function resolveAdminTheme(
  choice: AdminThemeChoice,
  systemPrefersDark: boolean,
): ResolvedAdminTheme {
  if (choice === "system") {
    return systemPrefersDark ? "midnight" : "petrol";
  }
  return choice;
}

export function isDarkAdminTheme(resolved: ResolvedAdminTheme): boolean {
  return resolved === "midnight" || resolved === "dhokra";
}

export function getThemeOption(id: AdminThemeChoice): AdminThemeOption {
  return ADMIN_THEMES.find((t) => t.id === id) ?? ADMIN_THEMES[0];
}

/**
 * Trigger a 350ms circular View Transition reveal originating from the clicked
 * element. Falls back to an instant update when unsupported or reduced motion
 * is requested.
 */
export function runThemeCircleTransition(
  originEl: HTMLElement | null,
  apply: () => void,
): void {
  const reduced =
    typeof window !== "undefined" &&
    typeof window.matchMedia === "function" &&
    window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  const doc = document as Document & {
    startViewTransition?: (cb: () => void) => {
      ready: Promise<void>;
    };
  };

  if (reduced || typeof doc.startViewTransition !== "function") {
    apply();
    return;
  }

  let x = window.innerWidth / 2;
  let y = window.innerHeight / 2;
  if (originEl) {
    const rect = originEl.getBoundingClientRect();
    x = rect.left + rect.width / 2;
    y = rect.top + rect.height / 2;
  }

  const endRadius = Math.hypot(
    Math.max(x, window.innerWidth - x),
    Math.max(y, window.innerHeight - y),
  );

  const transition = doc.startViewTransition(apply);
  void transition.ready
    .then(() => {
      document.documentElement.animate(
        {
          clipPath: [
            `circle(0px at ${x}px ${y}px)`,
            `circle(${endRadius}px at ${x}px ${y}px)`,
          ],
        },
        {
          duration: 350,
          easing: "cubic-bezier(0.2, 0, 0, 1)",
          pseudoElement: "::view-transition-new(root)",
        },
      );
    })
    .catch(() => {
      // Ignore cancelled transitions
    });
}
