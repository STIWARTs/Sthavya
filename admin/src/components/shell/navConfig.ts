import {
  Activity,
  CalendarDays,
  ClipboardCheck,
  Flag,
  House,
  MapPin,
  Users,
} from "lucide-react";
import type { NavItem } from "../CommandPalette";

export interface NavItemConfig {
  id: NavItem;
  label: string;
  icon: typeof House;
  group: "Work" | "Explore";
}

export const NAV_GROUPS: Array<{
  label: "Work" | "Explore";
  items: NavItemConfig[];
}> = [
  {
    label: "Work",
    items: [
      { id: "overview", label: "Overview", icon: House, group: "Work" },
      { id: "queue", label: "Review queue", icon: ClipboardCheck, group: "Work" },
      { id: "bookings", label: "Bookings", icon: CalendarDays, group: "Work" },
      { id: "reports", label: "Reports", icon: Flag, group: "Work" },
    ],
  },
  {
    label: "Explore",
    items: [
      { id: "map", label: "Map", icon: MapPin, group: "Explore" },
      { id: "owners", label: "Owners", icon: Users, group: "Explore" },
      { id: "activity", label: "Activity", icon: Activity, group: "Explore" },
    ],
  },
];

export const ALL_NAV_ITEMS: NavItemConfig[] = NAV_GROUPS.flatMap((g) => g.items);

export function getNavBadgeCount(
  id: NavItem,
  pendingCount: number,
  openReportsCount: number,
): number {
  if (id === "queue") return pendingCount;
  if (id === "reports") return openReportsCount;
  return 0;
}
