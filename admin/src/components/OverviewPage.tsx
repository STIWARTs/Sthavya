import { ChevronRight, Flag, Image as ImageIcon } from "lucide-react";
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
import {
  ErrorState,
  GlobalSearchInput,
  LoadingSkeleton,
} from "./FeedbackStates";
import { StatusBadge } from "./StatusBadge";

export function OverviewPage({
  listings,
  bookings,
  reports,
  loading,
  error,
  onRetry,
  searchQuery,
  onSearchChange,
  onSearchSubmit,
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
  searchQuery: string;
  onSearchChange: (q: string) => void;
  onSearchSubmit: (q: string) => void;
  onOpenQueue: (filter?: ListingStatus | "ALL", listingId?: string) => void;
  onOpenBookings: (bookingId?: string) => void;
  onOpenReports: (reportId?: string) => void;
}) {
  const submittedListings = listings.filter((l) => l.status !== "DRAFT");
  const pendingListings = submittedListings
    .filter((l) => l.status === "PENDING")
    .sort(
      (a, b) =>
        new Date(a.created_at).getTime() - new Date(b.created_at).getTime(),
    );
  const approvedCount = submittedListings.filter(
    (l) => l.status === "APPROVED",
  ).length;
  const rejectedCount = submittedListings.filter(
    (l) => l.status === "REJECTED",
  ).length;
  const suspendedCount = submittedListings.filter(
    (l) => l.status === "SUSPENDED",
  ).length;
  const openReports = reports.filter((r) => r.status === "OPEN");

  const metrics: Array<{
    label: string;
    value: number;
    onClick: () => void;
  }> = [
    {
      label: "Pending review",
      value: pendingListings.length,
      onClick: () => onOpenQueue("PENDING"),
    },
    {
      label: "Approved bays",
      value: approvedCount,
      onClick: () => onOpenQueue("APPROVED"),
    },
    {
      label: "Bookings",
      value: bookings.length,
      onClick: () => onOpenBookings(),
    },
    {
      label: "Open reports",
      value: openReports.length,
      onClick: () => onOpenReports(),
    },
  ];

  const statusBreakdown: Array<{
    status: ListingStatus;
    label: string;
    count: number;
    barClass: string;
  }> = [
    {
      status: "PENDING",
      label: "Pending review",
      count: pendingListings.length,
      barClass: "bg-pending-fg",
    },
    {
      status: "APPROVED",
      label: "Approved",
      count: approvedCount,
      barClass: "bg-success-fg",
    },
    {
      status: "REJECTED",
      label: "Rejected",
      count: rejectedCount,
      barClass: "bg-danger-fg",
    },
    {
      status: "SUSPENDED",
      label: "Suspended",
      count: suspendedCount,
      barClass: "bg-suspended-bg",
    },
  ];

  const maxStatusCount = Math.max(
    1,
    ...statusBreakdown.map((item) => item.count),
  );

  const recentBookings = bookings.slice(0, 5);

  return (
    <div className="mx-auto flex w-full max-w-[1440px] flex-col gap-6">
      <header className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-heading text-2xl font-bold leading-8 text-ink-900">
            Overview
          </h1>
          <p className="mt-1 text-sm text-ink-700">
            Verify spaces, watch bookings and resolve reports.
          </p>
        </div>
        <GlobalSearchInput
          value={searchQuery}
          onChange={onSearchChange}
          onSubmit={onSearchSubmit}
          placeholder="Search listings, localities, or refs"
          ariaLabel="Search listings, localities, or refs"
        />
      </header>

      {error && <ErrorState message={error} onRetry={onRetry} />}

      {/* Joined metrics strip */}
      <section
        aria-label="Key counts"
        className="grid grid-cols-2 divide-y divide-line rounded-xl border border-line bg-surface lg:grid-cols-4 lg:divide-x lg:divide-y-0"
      >
        {metrics.map((metric) => (
          <button
            key={metric.label}
            type="button"
            onClick={metric.onClick}
            className="flex flex-col items-start px-5 py-4 text-left transition hover:bg-ground"
          >
            <span className="text-[13px] font-medium text-ink-700">
              {metric.label}
            </span>
            <span className="mt-2 font-heading text-[32px] font-bold leading-9 text-blue-600 tabular-nums">
              {loading ? "—" : metric.value}
            </span>
          </button>
        ))}
      </section>

      {loading ? (
        <LoadingSkeleton rows={4} />
      ) : (
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-12">
          {/* 8 cols: Needs your attention */}
          <section className="lg:col-span-8">
            <div className="rounded-xl border border-line bg-surface">
              <div className="flex items-center justify-between border-b border-line px-5 py-4">
                <h2 className="font-heading text-[17px] font-semibold leading-6 text-ink-900">
                  Needs your attention
                </h2>
                <span className="text-xs text-ink-500 tabular-nums">
                  {pendingListings.length + openReports.length} items
                </span>
              </div>

              {pendingListings.length === 0 && openReports.length === 0 ? (
                <div className="p-4">
                  <EmptyState variant="queue" />
                </div>
              ) : (
                <div className="divide-y divide-line">
                  {pendingListings.map((listing) => (
                    <button
                      key={listing.id}
                      type="button"
                      onClick={() => onOpenQueue("PENDING", listing.id)}
                      className="flex w-full items-center justify-between gap-4 px-5 py-3.5 text-left transition hover:bg-ground"
                    >
                      <div className="flex min-w-0 items-center gap-3.5">
                        <div className="flex h-10 w-16 shrink-0 items-center justify-center overflow-hidden rounded-[8px] border border-line bg-ground text-ink-500">
                          <ImageIcon className="h-4 w-4" strokeWidth={1.75} />
                        </div>
                        <div className="min-w-0">
                          <div className="truncate text-[15px] font-semibold leading-[22px] text-ink-900">
                            {listing.title ?? "Untitled listing"}
                          </div>
                          <div className="mt-0.5 flex flex-wrap items-center gap-x-2 text-xs text-ink-500">
                            <span>{listing.locality ?? "Locality not set"}</span>
                            {listing.vehicle_types.length > 0 && (
                              <>
                                <span aria-hidden="true">·</span>
                                <span>
                                  {listing.vehicle_types
                                    .map(formatVehicleType)
                                    .join(", ")}
                                </span>
                              </>
                            )}
                          </div>
                        </div>
                      </div>

                      <div className="flex shrink-0 items-center gap-4">
                        <div className="hidden text-right sm:block">
                          <div className="text-sm font-semibold text-ink-900 tabular-nums">
                            {listing.hourly_rate_paise === null
                              ? "—"
                              : `${formatMoney(listing.hourly_rate_paise)}/hr`}
                          </div>
                          <div className="text-xs text-ink-500 tabular-nums">
                            Waiting {formatWaitDuration(listing.created_at)}
                          </div>
                        </div>
                        <ChevronRight
                          className="h-4 w-4 text-ink-500"
                          strokeWidth={1.75}
                        />
                      </div>
                    </button>
                  ))}

                  {openReports.map((report) => (
                    <button
                      key={report.id}
                      type="button"
                      onClick={() => onOpenReports(report.id)}
                      className="flex w-full items-center justify-between gap-4 px-5 py-3.5 text-left transition hover:bg-ground"
                    >
                      <div className="flex min-w-0 items-center gap-3.5">
                        <div className="flex h-10 w-16 shrink-0 items-center justify-center rounded-[8px] border border-line bg-pending-bg text-pending-fg">
                          <Flag className="h-4 w-4" strokeWidth={1.75} />
                        </div>
                        <div className="min-w-0">
                          <div className="truncate text-[15px] font-semibold leading-[22px] text-ink-900">
                            {report.listing_title}
                          </div>
                          <div className="mt-0.5 truncate text-xs text-ink-700">
                            {report.reason}
                          </div>
                        </div>
                      </div>

                      <div className="flex shrink-0 items-center gap-3">
                        <StatusBadge status={report.status} />
                        <ChevronRight
                          className="h-4 w-4 text-ink-500"
                          strokeWidth={1.75}
                        />
                      </div>
                    </button>
                  ))}
                </div>
              )}
            </div>
          </section>

          {/* 4 cols: Split panel (Listings by status + Recent bookings) */}
          <aside className="lg:col-span-4">
            <div className="divide-y divide-line rounded-xl border border-line bg-surface">
              <div className="p-5">
                <h2 className="font-heading text-[17px] font-semibold leading-6 text-ink-900">
                  Listings by status
                </h2>
                <div className="mt-4 space-y-3">
                  {statusBreakdown.map((item) => {
                    const widthPct =
                      item.count > 0
                        ? Math.max(8, (item.count / maxStatusCount) * 100)
                        : 0;
                    return (
                      <button
                        key={item.status}
                        type="button"
                        onClick={() => onOpenQueue(item.status)}
                        className="block w-full text-left group"
                      >
                        <div className="flex items-center justify-between text-xs">
                          <span className="font-medium text-ink-700 group-hover:text-blue-600">
                            {item.label}
                          </span>
                          <span className="font-semibold text-ink-900 tabular-nums">
                            {item.count}
                          </span>
                        </div>
                        <div className="mt-1.5 h-2 w-full overflow-hidden rounded-full bg-ground">
                          {widthPct > 0 && (
                            <div
                              className={`h-full rounded-full ${item.barClass}`}
                              style={{ width: `${widthPct}%` }}
                            />
                          )}
                        </div>
                      </button>
                    );
                  })}
                </div>
              </div>

              <div className="p-5">
                <div className="flex items-center justify-between">
                  <h2 className="font-heading text-[17px] font-semibold leading-6 text-ink-900">
                    Recent bookings
                  </h2>
                  <button
                    type="button"
                    onClick={() => onOpenBookings()}
                    className="text-xs font-medium text-blue-600 hover:text-blue-700 hover:underline"
                  >
                    View all
                  </button>
                </div>

                {recentBookings.length === 0 ? (
                  <p className="mt-3 text-sm text-ink-500">No bookings yet.</p>
                ) : (
                  <div className="mt-3 divide-y divide-line">
                    {recentBookings.map((booking) => (
                      <button
                        key={booking.id}
                        type="button"
                        onClick={() => onOpenBookings(booking.id)}
                        className="flex w-full items-center justify-between gap-3 py-2.5 text-left transition hover:bg-ground/60"
                      >
                        <div className="min-w-0">
                          <div className="truncate text-sm font-medium text-ink-900">
                            {booking.listing}
                          </div>
                          <div className="mt-0.5 flex items-center gap-2 text-xs text-ink-500">
                            <span className="font-mono">
                              {formatShortRef(booking.id)}
                            </span>
                            <span aria-hidden="true">·</span>
                            <span>{formatVehicleType(booking.vehicle)}</span>
                          </div>
                        </div>
                        <div className="shrink-0 text-right">
                          <div className="text-sm font-semibold text-ink-900 tabular-nums">
                            {formatMoney(booking.amount_paise)}
                          </div>
                        </div>
                      </button>
                    ))}
                  </div>
                )}
              </div>
            </div>
          </aside>
        </div>
      )}
    </div>
  );
}
