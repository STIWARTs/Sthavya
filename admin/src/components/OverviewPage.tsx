import {
  ArrowUpRight,
  BadgeCheck,
  CalendarDays,
  ChevronRight,
  ClipboardCheck,
  Flag,
  Image as ImageIcon,
} from "lucide-react";
import type {
  AdminListing,
  DemoBooking,
  DemoReport,
  ListingStatus,
} from "../types";
import {
  formatMoney,
  formatShortRef,
  formatVehicleType,
  formatWaitDuration,
} from "../utils/format";
import { EmptyState } from "./EmptyState";
import { CountUp } from "./CountUp";
import { ErrorState, LoadingSkeleton } from "./FeedbackStates";
import { PageHeader } from "./shell/PageHeader";
import { StatusBadge } from "./StatusBadge";

function formatAttentionBadge(
  pendingCount: number,
  openReportsCount: number,
): string {
  const parts: string[] = [];
  if (pendingCount > 0) {
    parts.push(`${pendingCount} pending ${pendingCount === 1 ? "listing" : "listings"}`);
  }
  if (openReportsCount > 0) {
    parts.push(`${openReportsCount} open ${openReportsCount === 1 ? "report" : "reports"}`);
  }
  return parts.length > 0 ? parts.join(" · ") : "All clear";
}

export function OverviewPage({
  listings,
  bookings,
  reports,
  loading,
  error,
  onRetry,
  onOpenQueue,
  onOpenBookings,
  onOpenReports,
}: {
  listings: AdminListing[];
  bookings: DemoBooking[];
  reports: DemoReport[];
  loading: boolean;
  error: string | null;
  onRetry: () => void;
  searchQuery?: string;
  onSearchChange?: (q: string) => void;
  onSearchSubmit?: (q: string) => void;
  onOpenQueue: (filter?: ListingStatus | "ALL", listingId?: string) => void;
  onOpenBookings: (bookingId?: string) => void;
  onOpenReports: (reportId?: string) => void;
}) {
  const submittedListings = listings.filter((listing) => listing.status !== "DRAFT");
  const pendingListings = submittedListings
    .filter((listing) => listing.status === "PENDING")
    .sort(
      (a, b) =>
        new Date(a.created_at).getTime() - new Date(b.created_at).getTime(),
    );
  const approvedCount = submittedListings.filter(
    (listing) => listing.status === "APPROVED",
  ).length;
  const openReports = reports.filter((report) => report.status === "OPEN");

  // Order KPIs by urgency: Pending review, Open reports, Bookings, Approved bays
  const metrics = [
    {
      label: "Pending review",
      value: pendingListings.length,
      icon: ClipboardCheck,
      urgent: pendingListings.length > 0,
      onClick: () => onOpenQueue("PENDING"),
    },
    {
      label: "Open reports",
      value: openReports.length,
      icon: Flag,
      urgent: openReports.length > 0,
      onClick: () => onOpenReports(),
    },
    {
      label: "Bookings",
      value: bookings.length,
      icon: CalendarDays,
      urgent: false,
      onClick: () => onOpenBookings(),
    },
    {
      label: "Approved bays",
      value: approvedCount,
      icon: BadgeCheck,
      urgent: false,
      onClick: () => onOpenQueue("APPROVED"),
    },
  ];

  // Today: active vs upcoming bookings from existing status values
  const activeBookings = bookings.filter(
    (b) => b.status === "CHECKED_IN" || b.status === "OVERTIME",
  );
  const upcomingBookings = bookings.filter((b) => b.status === "CONFIRMED");

  // Listings by locality bar chart data (computed from real listings)
  const localityCounts = new Map<string, number>();
  for (const listing of submittedListings) {
    const loc = (listing.locality ?? "Unspecified").trim() || "Unspecified";
    localityCounts.set(loc, (localityCounts.get(loc) ?? 0) + 1);
  }
  const localityBars = Array.from(localityCounts.entries())
    .map(([locality, count]) => ({ locality, count }))
    .sort((a, b) => b.count - a.count)
    .slice(0, 6);
  const maxLocalityCount = Math.max(
    1,
    ...localityBars.map((item) => item.count),
  );

  // Recent bookings (compact table)
  const recentBookings = bookings.slice(0, 6);

  return (
    <div className="flex w-full flex-col gap-5">
      <PageHeader title="Overview" />
      {error && <ErrorState message={error} onRetry={onRetry} />}

      {/* 4 compact clickable KPI cards ordered by urgency */}
      <section
        aria-label="Key counts"
        className="grid grid-cols-2 gap-3 lg:grid-cols-4"
      >
        {metrics.map((metric) => {
          const Icon = metric.icon;
          const isZero = !loading && metric.value === 0;
          return (
            <button
              key={metric.label}
              type="button"
              onClick={metric.onClick}
              className={`group flex min-h-[84px] items-start justify-between gap-3 rounded-[12px] border border-border bg-card p-4 text-left transition-colors hover:bg-accent ${
                metric.urgent ? "border-l-[3px] border-l-signal" : ""
              }`}
            >
              <span>
                <span className="block text-[13px] font-medium text-muted-foreground">
                  {metric.label}
                </span>
                <span
                  className={`mt-1 block font-heading text-[28px] font-bold leading-8 tabular-nums ${
                    isZero ? "text-muted-foreground" : "text-foreground"
                  }`}
                >
                  {loading ? (
                    "—"
                  ) : (
                    <CountUp value={metric.value} sessionKey={`kpi-${metric.label}`} />
                  )}
                </span>
              </span>
              <Icon
                className="mt-0.5 h-[18px] w-[18px] shrink-0 text-muted-foreground group-hover:text-primary"
                strokeWidth={1.75}
                aria-hidden="true"
              />
            </button>
          );
        })}
      </section>

      {loading ? (
        <LoadingSkeleton rows={4} />
      ) : (
        <div className="grid grid-cols-1 gap-4 lg:grid-cols-12">
          {/* Needs attention (2/3) */}
          <section className="overflow-hidden rounded-[12px] border border-border bg-card lg:col-span-8">
            <div className="flex flex-wrap items-center justify-between gap-2 border-b border-border px-4 py-3">
              <h2 className="text-[16px] font-semibold text-foreground">
                Needs attention
              </h2>
              <span
                className={`inline-flex items-center rounded-full px-2.5 py-0.5 text-[12px] font-medium tabular-nums ${
                  pendingListings.length + openReports.length > 0
                    ? "bg-warning-bg text-warning"
                    : "bg-neutral-bg text-neutral"
                }`}
              >
                {formatAttentionBadge(
                  pendingListings.length,
                  openReports.length,
                )}
              </span>
            </div>

            {pendingListings.length === 0 && openReports.length === 0 ? (
              <div className="p-4">
                <EmptyState
                  variant="queue"
                  title="Nothing is waiting for review right now."
                  action={
                    <button
                      type="button"
                      onClick={() => onOpenQueue("APPROVED")}
                      className="inline-flex h-9 items-center rounded-[8px] border border-border bg-card px-3 text-[13px] font-medium text-foreground hover:bg-accent"
                    >
                      View approved listings
                    </button>
                  }
                />
              </div>
            ) : (
              <div className="divide-y divide-border">
                {pendingListings.map((listing) => (
                  <button
                    key={listing.id}
                    type="button"
                    onClick={() => onOpenQueue("PENDING", listing.id)}
                    className="group flex min-h-[68px] w-full items-center justify-between gap-4 px-4 py-3 text-left transition-colors hover:bg-accent"
                  >
                    <span className="flex min-w-0 items-center gap-3">
                      <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-[8px] border border-border bg-muted text-muted-foreground">
                        <ImageIcon
                          className="h-[18px] w-[18px]"
                          strokeWidth={1.75}
                          aria-hidden="true"
                        />
                      </span>
                      <span className="min-w-0">
                        <span className="block truncate text-[14px] font-semibold text-foreground">
                          {listing.title ?? "Untitled listing"}
                        </span>
                        <span className="block truncate text-[12px] text-muted-foreground">
                          {listing.locality ?? "Locality not set"}
                        </span>
                      </span>
                    </span>
                    <span className="flex shrink-0 items-center gap-3">
                      <span className="hidden text-right sm:block">
                        <span className="block text-[13px] font-semibold text-foreground tabular-nums">
                          {listing.hourly_rate_paise === null
                            ? "—"
                            : `${formatMoney(listing.hourly_rate_paise)}/hr`}
                        </span>
                        <span className="block text-[12px] text-muted-foreground tabular-nums">
                          Waiting {formatWaitDuration(listing.created_at)}
                        </span>
                      </span>
                      <ChevronRight
                        className="h-4 w-4 text-muted-foreground group-hover:text-primary"
                        strokeWidth={1.75}
                        aria-hidden="true"
                      />
                    </span>
                  </button>
                ))}

                {openReports.map((report) => (
                  <button
                    key={report.id}
                    type="button"
                    onClick={() => onOpenReports(report.id)}
                    className="group flex min-h-[68px] w-full items-center justify-between gap-4 px-4 py-3 text-left transition-colors hover:bg-accent"
                  >
                    <span className="flex min-w-0 items-center gap-3">
                      <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-[8px] bg-warning-bg text-warning">
                        <Flag
                          className="h-[18px] w-[18px]"
                          strokeWidth={1.75}
                          aria-hidden="true"
                        />
                      </span>
                      <span className="min-w-0">
                        <span className="block truncate text-[14px] font-semibold text-foreground">
                          {report.listing_title}
                        </span>
                        <span className="block truncate text-[12px] text-muted-foreground">
                          {report.reason}
                        </span>
                      </span>
                    </span>
                    <span className="flex shrink-0 items-center gap-3">
                      <StatusBadge status={report.status} />
                      <ChevronRight
                        className="h-4 w-4 text-muted-foreground group-hover:text-primary"
                        strokeWidth={1.75}
                        aria-hidden="true"
                      />
                    </span>
                  </button>
                ))}
              </div>
            )}
          </section>

          {/* Today (1/3): active and upcoming */}
          <section className="overflow-hidden rounded-[12px] border border-border bg-card lg:col-span-4">
            <div className="border-b border-border px-4 py-3">
              <h2 className="text-[16px] font-semibold text-foreground">
                Today
              </h2>
            </div>
            <div className="grid grid-cols-2 divide-x divide-border border-b border-border">
              <div className="p-4">
                <p className="text-[12px] text-muted-foreground">Active now</p>
                <p
                  className={`mt-1 font-heading text-[24px] font-bold tabular-nums ${
                    activeBookings.length === 0
                      ? "text-muted-foreground"
                      : "text-foreground"
                  }`}
                >
                  {activeBookings.length}
                </p>
              </div>
              <div className="p-4">
                <p className="text-[12px] text-muted-foreground">Upcoming</p>
                <p
                  className={`mt-1 font-heading text-[24px] font-bold tabular-nums ${
                    upcomingBookings.length === 0
                      ? "text-muted-foreground"
                      : "text-foreground"
                  }`}
                >
                  {upcomingBookings.length}
                </p>
              </div>
            </div>
            <div className="p-4">
              {activeBookings.length === 0 && upcomingBookings.length === 0 ? (
                <p className="text-[13px] text-muted-foreground">
                  No active or upcoming bookings.
                </p>
              ) : (
                <ul className="space-y-2">
                  {[...activeBookings, ...upcomingBookings]
                    .slice(0, 4)
                    .map((booking) => (
                      <li key={booking.id}>
                        <button
                          type="button"
                          onClick={() => onOpenBookings(booking.id)}
                          className="flex w-full items-center justify-between gap-2 rounded-[8px] px-2 py-1.5 text-left text-[13px] hover:bg-accent"
                        >
                          <span className="truncate font-medium text-foreground">
                            {booking.listing}
                          </span>
                          <StatusBadge status={booking.status} />
                        </button>
                      </li>
                    ))}
                </ul>
              )}
            </div>
          </section>

          {/* Bookings, last 7 days (bar) */}
          <section className="overflow-hidden rounded-[12px] border border-border bg-card lg:col-span-6">
            <div className="flex items-center justify-between gap-2 border-b border-border px-4 py-3">
              <h2 className="text-[16px] font-semibold text-foreground">
                Bookings, last 7 days
              </h2>
              <span className="text-[12px] font-medium text-muted-foreground tabular-nums">
                {bookings.length} total
              </span>
            </div>
            <div className="flex min-h-[168px] flex-col items-center justify-center p-4 text-center">
              <p className="text-[13px] text-muted-foreground">
                Daily booking timestamps are not returned by the current demo
                dataset.
              </p>
              <button
                type="button"
                onClick={() => onOpenBookings()}
                className="mt-3 inline-flex h-9 items-center gap-1 rounded-[8px] border border-border bg-card px-3 text-[13px] font-medium text-primary hover:bg-accent"
              >
                Open bookings
                <ArrowUpRight className="h-4 w-4" strokeWidth={1.75} />
              </button>
            </div>
          </section>

          {/* Listings by locality (bar) */}
          <section className="overflow-hidden rounded-[12px] border border-border bg-card lg:col-span-6">
            <div className="flex items-center justify-between gap-2 border-b border-border px-4 py-3">
              <h2 className="text-[16px] font-semibold text-foreground">
                Listings by locality
              </h2>
              <span className="text-[12px] font-medium text-muted-foreground tabular-nums">
                {submittedListings.length} submitted
              </span>
            </div>
            <div className="p-4">
              {localityBars.length === 0 ? (
                <p className="py-10 text-center text-[13px] text-muted-foreground">
                  No submitted listings yet.
                </p>
              ) : (
                <div className="space-y-3" role="list" aria-label="Listings by locality">
                  {localityBars.map((item) => {
                    const widthPct = Math.max(
                      6,
                      Math.round((item.count / maxLocalityCount) * 100),
                    );
                    return (
                      <div key={item.locality} role="listitem" className="space-y-1">
                        <div className="flex items-center justify-between gap-2 text-[13px]">
                          <span className="truncate font-medium text-foreground">
                            {item.locality}
                          </span>
                          <span className="shrink-0 font-semibold text-foreground tabular-nums">
                            {item.count}
                          </span>
                        </div>
                        <div className="h-2 w-full overflow-hidden rounded-full bg-muted">
                          <div
                            className="h-full rounded-full bg-primary transition-[width] duration-300"
                            style={{ width: `${widthPct}%` }}
                          />
                        </div>
                      </div>
                    );
                  })}
                </div>
              )}
            </div>
          </section>

          {/* Recent bookings table */}
          <section className="overflow-hidden rounded-[12px] border border-border bg-card lg:col-span-12">
            <div className="flex items-center justify-between gap-3 border-b border-border px-4 py-3">
              <h2 className="text-[16px] font-semibold text-foreground">
                Recent bookings
              </h2>
              <button
                type="button"
                onClick={() => onOpenBookings()}
                className="inline-flex h-8 items-center gap-1 rounded-[8px] px-2.5 text-[13px] font-medium text-primary hover:bg-accent"
              >
                All bookings
                <ArrowUpRight className="h-4 w-4" strokeWidth={1.75} />
              </button>
            </div>

            {recentBookings.length === 0 ? (
              <div className="p-4">
                <EmptyState
                  variant="bookings"
                  title="No bookings yet. Reservations will appear here."
                />
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full border-collapse text-left text-[13px]">
                  <thead className="border-b border-border bg-muted/40 text-muted-foreground">
                    <tr>
                      <th className="px-4 py-2.5 font-medium">Ref</th>
                      <th className="px-4 py-2.5 font-medium">Space</th>
                      <th className="px-4 py-2.5 font-medium">Vehicle</th>
                      <th className="px-4 py-2.5 text-right font-medium">Amount</th>
                      <th className="px-4 py-2.5 font-medium">Status</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-border">
                    {recentBookings.map((booking) => (
                      <tr
                        key={booking.id}
                        tabIndex={0}
                        onClick={() => onOpenBookings(booking.id)}
                        onKeyDown={(e) => {
                          if (e.key === "Enter" || e.key === " ") {
                            e.preventDefault();
                            onOpenBookings(booking.id);
                          }
                        }}
                        className="cursor-pointer transition-colors hover:bg-accent"
                      >
                        <td className="px-4 py-2.5 font-mono text-[12px] text-foreground tabular-nums">
                          {formatShortRef(booking.id)}
                        </td>
                        <td className="max-w-[260px] truncate px-4 py-2.5 font-medium text-foreground">
                          {booking.listing}
                        </td>
                        <td className="px-4 py-2.5 text-muted-foreground">
                          {formatVehicleType(booking.vehicle)}
                        </td>
                        <td className="px-4 py-2.5 text-right font-semibold text-foreground tabular-nums">
                          {formatMoney(booking.amount_paise)}
                        </td>
                        <td className="px-4 py-2.5">
                          <StatusBadge status={booking.status} />
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </section>
        </div>
      )}
    </div>
  );
}
