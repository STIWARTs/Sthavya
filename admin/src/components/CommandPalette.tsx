import { useEffect, useMemo, useRef, useState } from "react";
import {
  Activity,
  CalendarDays,
  ClipboardCheck,
  Flag,
  House,
  MapPin,
  Palette,
  PanelLeft,
  PanelTop,
  Search,
  UserRound,
  Users,
} from "lucide-react";
import type { AdminListing, DemoBooking } from "../types";
import type { AdminLayout } from "../utils/adminLayout";
import { ADMIN_THEMES, type AdminThemeChoice } from "../utils/adminTheme";
import { formatShortRef } from "../utils/format";

export type NavItem =
  | "overview"
  | "queue"
  | "bookings"
  | "reports"
  | "map"
  | "owners"
  | "activity";

interface PaletteItem {
  id: string;
  group: "Pages" | "Layouts" | "Themes" | "Listings" | "Owners" | "Bookings";
  label: string;
  subtitle?: string;
  icon: typeof House;
  onSelect: () => void;
}

export function CommandPalette({
  open,
  onClose,
  listings,
  bookings,
  onNavigate,
  onOpenListing,
  onOpenBooking,
  onOpenOwner,
  onSelectTheme,
  onSelectLayout,
}: {
  open: boolean;
  onClose: () => void;
  listings: AdminListing[];
  bookings: DemoBooking[];
  onNavigate: (item: NavItem) => void;
  onOpenListing: (listingId: string) => void;
  onOpenBooking: (bookingId: string) => void;
  onOpenOwner: (ownerName: string) => void;
  onSelectTheme?: (theme: AdminThemeChoice) => void;
  onSelectLayout?: (layout: AdminLayout) => void;
}) {
  const [query, setQuery] = useState("");
  const [activeIndex, setActiveIndex] = useState(0);
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    if (open) {
      setQuery("");
      setActiveIndex(0);
      window.setTimeout(() => inputRef.current?.focus(), 0);
    }
  }, [open]);

  const items = useMemo<PaletteItem[]>(() => {
    const q = query.trim().toLowerCase();

    const pages: PaletteItem[] = [
      {
        id: "page-overview",
        group: "Pages",
        label: "Overview",
        subtitle: "Work",
        icon: House,
        onSelect: () => onNavigate("overview"),
      },
      {
        id: "page-queue",
        group: "Pages",
        label: "Review queue",
        subtitle: "Work",
        icon: ClipboardCheck,
        onSelect: () => onNavigate("queue"),
      },
      {
        id: "page-bookings",
        group: "Pages",
        label: "Bookings",
        subtitle: "Work",
        icon: CalendarDays,
        onSelect: () => onNavigate("bookings"),
      },
      {
        id: "page-reports",
        group: "Pages",
        label: "Reports",
        subtitle: "Work",
        icon: Flag,
        onSelect: () => onNavigate("reports"),
      },
      {
        id: "page-map",
        group: "Pages",
        label: "Map",
        subtitle: "Explore",
        icon: MapPin,
        onSelect: () => onNavigate("map"),
      },
      {
        id: "page-owners",
        group: "Pages",
        label: "Owners",
        subtitle: "Explore",
        icon: Users,
        onSelect: () => onNavigate("owners"),
      },
      {
        id: "page-activity",
        group: "Pages",
        label: "Activity",
        subtitle: "Explore",
        icon: Activity,
        onSelect: () => onNavigate("activity"),
      },
    ];

    const listingItems: PaletteItem[] = listings
      .filter((l) => l.status !== "DRAFT")
      .map((l) => ({
        id: `listing-${l.id}`,
        group: "Listings",
        label: l.title ?? "Untitled listing",
        subtitle: l.locality ?? "Locality not set",
        icon: ClipboardCheck,
        onSelect: () => onOpenListing(l.id),
      }));

    const ownerNames = Array.from(
      new Set(
        listings
          .map((l) => l.owner_name?.trim())
          .filter((name): name is string => Boolean(name)),
      ),
    );
    const ownerItems: PaletteItem[] = ownerNames.map((name) => ({
      id: `owner-${name}`,
      group: "Owners",
      label: name,
      subtitle: "Owner",
      icon: UserRound,
      onSelect: () => onOpenOwner(name),
    }));

    const bookingItems: PaletteItem[] = bookings.map((b) => ({
      id: `booking-${b.id}`,
      group: "Bookings",
      label: formatShortRef(b.id),
      subtitle: b.listing,
      icon: CalendarDays,
      onSelect: () => onOpenBooking(b.id),
    }));

    const themeItems: PaletteItem[] = onSelectTheme
      ? ADMIN_THEMES.map((theme) => ({
          id: `theme-${theme.id}`,
          group: "Themes",
          label: `Theme: ${theme.label}`,
          subtitle: theme.description,
          icon: Palette,
          onSelect: () => onSelectTheme(theme.id),
        }))
      : [];

    const layoutItems: PaletteItem[] = onSelectLayout
      ? [
          {
            id: "layout-sidebar",
            group: "Layouts",
            label: "Layout: Sidebar",
            subtitle: "Vertical left navigation",
            icon: PanelLeft,
            onSelect: () => onSelectLayout("sidebar"),
          },
          {
            id: "layout-topbar",
            group: "Layouts",
            label: "Layout: Top bar",
            subtitle: "Single horizontal bar",
            icon: PanelTop,
            onSelect: () => onSelectLayout("topbar"),
          },
        ]
      : [];

    const all = [
      ...pages,
      ...listingItems,
      ...ownerItems,
      ...bookingItems,
      ...layoutItems,
      ...themeItems,
    ];
    if (!q) return all.slice(0, 14);
    return all
      .filter(
        (item) =>
          item.label.toLowerCase().includes(q) ||
          (item.subtitle ?? "").toLowerCase().includes(q) ||
          item.group.toLowerCase().includes(q),
      )
      .slice(0, 20);
  }, [query, listings, bookings, onNavigate, onOpenListing, onOpenBooking, onOpenOwner, onSelectTheme, onSelectLayout]);

  useEffect(() => {
    setActiveIndex(0);
  }, [query]);

  if (!open) return null;

  function handleKeyDown(e: React.KeyboardEvent) {
    if (e.key === "Escape") {
      e.preventDefault();
      onClose();
    } else if (e.key === "ArrowDown") {
      e.preventDefault();
      setActiveIndex((prev) => (items.length ? (prev + 1) % items.length : 0));
    } else if (e.key === "ArrowUp") {
      e.preventDefault();
      setActiveIndex((prev) =>
        items.length ? (prev - 1 + items.length) % items.length : 0,
      );
    } else if (e.key === "Enter" && items[activeIndex]) {
      e.preventDefault();
      items[activeIndex].onSelect();
      onClose();
    }
  }

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Command palette"
      className="fixed inset-0 z-50 flex items-start justify-center px-4 pt-[12vh]"
      onKeyDown={handleKeyDown}
    >
      <div
        className="fixed inset-0 bg-foreground/30"
        onClick={onClose}
        aria-hidden="true"
      />
      <div className="shadow-float relative z-10 w-full max-w-lg overflow-hidden rounded-[12px] border border-border bg-popover text-popover-foreground">
        <div className="flex items-center gap-2.5 border-b border-border px-3.5">
          <Search
            className="h-[18px] w-[18px] shrink-0 text-muted-foreground"
            strokeWidth={1.75}
            aria-hidden="true"
          />
          <input
            ref={inputRef}
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Jump to a page, listing, owner, or booking ref..."
            aria-label="Search commands"
            className="h-12 w-full bg-transparent text-sm text-foreground placeholder:text-muted-foreground focus:outline-none"
          />
          <kbd className="rounded border border-border bg-muted px-1.5 py-0.5 font-mono text-[12px] text-muted-foreground">
            Esc
          </kbd>
        </div>

        <div className="max-h-[360px] overflow-y-auto p-2">
          {items.length === 0 ? (
            <p className="px-3 py-8 text-center text-sm text-muted-foreground">
              No matches for "{query}".
            </p>
          ) : (
            <ul role="listbox" className="space-y-0.5">
              {items.map((item, idx) => {
                const Icon = item.icon;
                const isSelected = idx === activeIndex;
                return (
                  <li key={item.id}>
                    <button
                      type="button"
                      role="option"
                      aria-selected={isSelected}
                      onMouseEnter={() => setActiveIndex(idx)}
                      onClick={() => {
                        item.onSelect();
                        onClose();
                      }}
                      className={`flex h-9 w-full items-center justify-between gap-3 rounded-[8px] px-2.5 text-left text-sm transition-colors ${
                        isSelected
                          ? "bg-primary-soft text-primary"
                          : "text-foreground hover:bg-accent"
                      }`}
                    >
                      <span className="flex min-w-0 items-center gap-2.5">
                        <Icon
                          className="h-[16px] w-[16px] shrink-0"
                          strokeWidth={1.75}
                          aria-hidden="true"
                        />
                        <span className="truncate font-medium">{item.label}</span>
                      </span>
                      <span className="shrink-0 text-[12px] text-muted-foreground">
                        {item.subtitle ?? item.group}
                      </span>
                    </button>
                  </li>
                );
              })}
            </ul>
          )}
        </div>
      </div>
    </div>
  );
}
