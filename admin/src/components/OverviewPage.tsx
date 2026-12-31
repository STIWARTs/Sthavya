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
  const rejectedCount = submittedListings.filter(
    (listing) => listing.status === "REJECTED",
  ).length;
  const suspendedCount = submittedListings.filter(
    (listing) => listing.status === "SUSPENDED",
  ).length;
  const openReports = reports.filter((report) => report.status === "OPEN");
  const metrics = [
    {
      label: "Pending review",
      detail: "Listings awaiting a decision",
      value: pendingListings.length,
      icon: ClipboardCheck,
      onClick: () => onOpenQueue("PENDING"),
    },
    {
      label: "Approved bays",
      detail: "Listings approved for booking",
      value: approvedCount,
      icon: BadgeCheck,
      onClick: () => onOpenQueue("APPROVED"),
    },
    {
      label: "Bookings",
      detail: "Current reservations",
      value: bookings.length,
      icon: CalendarDays,
      onClick: () => onOpenBookings(),
    },
    {
      label: "Open reports",
      detail: "Reports needing follow-up",
      value: openReports.length,
      icon: Flag,
      onClick: () => onOpenReports(),
    },
  ];

  const statusBreakdown: Array<{
    status: ListingStatus;
    label: string;
    count: number;
    color: string;
  }> = [
    {
      status: "PENDING",
      label: "Pending review",
      count: pendingListings.length,
      color: "var(--pending-fg)",
    },
    {
      status: "APPROVED",
      label: "Approved",
      count: approvedCount,
      color: "var(--success-fg)",
    },
    {
      status: "REJECTED",
      label: "Rejected",
      count: rejectedCount,
      color: "var(--danger-fg)",
    },
    {
      status: "SUSPENDED",
      label: "Suspended",
      count: suspendedCount,
      color: "var(--suspended-bg)",
    },
  ];
  const totalSubmitted = statusBreakdown.reduce(
    (total, item) => total + item.count,
    0,
  );
  let chartOffset = 0;
  const chartStops = statusBreakdown.map((item) => {
    const nextOffset =
      chartOffset + (totalSubmitted ? (item.count / totalSubmitted) * 360 : 0);
    const stop = `${item.color} ${chartOffset}deg ${nextOffset}deg`;
    chartOffset = nextOffset;
    return stop;
  });
  const ringStyle = {
    background:
      totalSubmitted > 0
        ? `conic-gradient(${chartStops.join(", ")})`
        : "var(--neutral-bg)",
  };
  const recentBookings = bookings.slice(0, 5);

  return (
    <div className="ops-page overview-page mx-auto flex w-full max-w-[1480px] flex-col gap-7">
      <header className="ops-page-header flex flex-wrap items-end justify-between gap-5">
        <div className="max-w-[620px]">
          <div className="mb-2 flex items-center gap-2 text-sm font-semibold text-route">
            <span className="bay-line" aria-hidden="true" />
            Raipur operations
          </div>
          <h1 className="font-heading text-[32px] font-bold leading-tight tracking-[-0.035em] text-ink-900 sm:text-[38px]">
            Operations overview
          </h1>
          <p className="mt-2 max-w-[520px] text-[15px] leading-6 text-ink-700">
            Review listings, track bookings, and resolve reports.
          </p>
        </div>
        <div className="flex w-full flex-wrap items-center gap-3 sm:w-auto sm:justify-end">
          <GlobalSearchInput
            value={searchQuery}
            onChange={onSearchChange}
            onSubmit={onSearchSubmit}
            placeholder="Search spaces, localities, refs"
            ariaLabel="Search listings, localities, or refs"
          />
        </div>
      </header>

      {error && <ErrorState message={error} onRetry={onRetry} />}

      <section
        aria-label="Key counts"
        className="ops-metric-strip grid grid-cols-2 overflow-hidden rounded-2xl border border-line bg-surface lg:grid-cols-4"
      >
        {metrics.map((metric, index) => {
          const Icon = metric.icon;
          return (
            <button
              key={metric.label}
              type="button"
              onClick={metric.onClick}
              className={`ops-metric group relative flex min-h-[126px] items-start justify-between gap-3 px-4 py-4 text-left transition-colors hover:bg-blue-50/60 sm:gap-4 sm:px-6 sm:py-5 ${
                index % 2 === 1 ? "border-l border-line" : ""
              } ${
                index > 1 ? "border-t border-line lg:border-t-0" : ""
              } ${
                index > 0 ? "lg:border-l lg:border-line" : ""
              }`}
            >
              <span className="absolute inset-x-0 top-0 h-[3px] scale-x-0 bg-marking transition-transform duration-200 group-hover:scale-x-100" />
              <span>
                <span className="ops-metric-label block text-[13px] font-semibold text-ink-700">
                  {metric.label}
                </span>
                <span className="ops-metric-value mt-2 block font-heading text-[34px] font-bold leading-none tracking-tight text-ink-900 tabular-nums">
                  {loading ? "—" : metric.value}
                </span>
                <span className="ops-metric-detail mt-2 block text-xs text-ink-500">
                  {metric.detail}
                </span>
              </span>
              <Icon
                className="mt-0.5 h-[18px] w-[18px] shrink-0 text-ink-500 transition-colors group-hover:text-route"
                strokeWidth={1.7}
                aria-hidden="true"
              />
            </button>
          );
        })}
      </section>

      {loading ? (
        <LoadingSkeleton rows={4} />
      ) : (
        <div className="grid grid-cols-1 gap-5 xl:grid-cols-12">
          <section className="ops-panel ops-work-queue overflow-hidden rounded-2xl border border-line bg-surface xl:col-span-8">
            <div className="flex flex-wrap items-center justify-between gap-3 border-b border-line px-5 py-4 sm:px-6">
              <div>
                <h2 className="font-heading text-[19px] font-bold leading-6 text-ink-900">
                  Next up
                </h2>
                <p className="mt-1 text-[13px] text-ink-500">
                  Listings and reports that need an operator.
                </p>
              </div>
              <span className="rounded-full bg-ground px-2.5 py-1 text-xs font-medium text-ink-700 tabular-nums">
                {pendingListings.length + openReports.length} to review
              </span>
            </div>

            {pendingListings.length === 0 && openReports.length === 0 ? (
              <div className="p-5">
                <EmptyState variant="queue" />
              </div>
            ) : (
              <div className="divide-y divide-line">
                {pendingListings.map((listing) => (
                  <button
                    key={listing.id}
                    type="button"
                    onClick={() => onOpenQueue("PENDING", listing.id)}
                    className="ops-list-row group flex min-h-[82px] w-full items-center justify-between gap-4 px-5 py-4 text-left transition-colors hover:bg-ground/70 sm:px-6"
                  >
                    <span className="flex min-w-0 items-center gap-4">
                      <span className="flex h-11 w-[58px] shrink-0 items-center justify-center rounded-lg border border-line bg-ground text-ink-500">
                        <ImageIcon
                          className="h-[18px] w-[18px]"
                          strokeWidth={1.7}
                          aria-hidden="true"
                        />
                      </span>
                      <span className="min-w-0">
                        <span className="block truncate text-[15px] font-semibold text-ink-900">
                          {listing.title ?? "Untitled listing"}
                        </span>
                        <span className="mt-1 flex flex-wrap items-center gap-x-2 text-[13px] text-ink-500">
                          <span>{listing.locality ?? "Locality not set"}</span>
                          {listing.vehicle_types.length > 0 && (
                            <>
                              <span aria-hidden="true" className="text-line">
                                /
                              </span>
                              <span>
                                {listing.vehicle_types
                                  .map(formatVehicleType)
                                  .join(", ")}
                              </span>
                            </>
                          )}
                        </span>
                      </span>
                    </span>

                    <span className="flex shrink-0 items-center gap-4">
                      <span className="hidden text-right sm:block">
                        <span className="block text-sm font-semibold text-ink-900 tabular-nums">
                          {listing.hourly_rate_paise === null
                            ? "—"
                            : `${formatMoney(listing.hourly_rate_paise)}/hr`}
                        </span>
                        <span className="mt-1 block text-xs text-ink-500 tabular-nums">
                          Waiting {formatWaitDuration(listing.created_at)}
                        </span>
                      </span>
                      <ChevronRight
                        className="h-4 w-4 text-ink-500 transition-transform group-hover:translate-x-0.5 group-hover:text-route"
                        strokeWidth={1.8}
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
                    className="ops-list-row group flex min-h-[82px] w-full items-center justify-between gap-4 px-5 py-4 text-left transition-colors hover:bg-ground/70 sm:px-6"
                  >
                    <span className="flex min-w-0 items-center gap-4">
                      <span className="flex h-11 w-[58px] shrink-0 items-center justify-center rounded-lg border border-pending-fg/15 bg-pending-bg text-pending-fg">
                        <Flag
                          className="h-[18px] w-[18px]"
                          strokeWidth={1.7}
                          aria-hidden="true"
                        />
                      </span>
                      <span className="min-w-0">
                        <span className="block truncate text-[15px] font-semibold text-ink-900">
                          {report.listing_title}
                        </span>
                        <span className="mt-1 block truncate text-[13px] text-ink-500">
                          {report.reason}
                        </span>
                      </span>
                    </span>

                    <span className="flex shrink-0 items-center gap-3">
                      <StatusBadge status={report.status} />
                      <ChevronRight
                        className="h-4 w-4 text-ink-500 transition-transform group-hover:translate-x-0.5 group-hover:text-route"
                        strokeWidth={1.8}
                        aria-hidden="true"
                      />
                    </span>
                  </button>
                ))}
              </div>
            )}
          </section>

          <aside className="ops-panel ops-status-panel overflow-hidden rounded-2xl border border-line bg-surface xl:col-span-4">
            <div className="border-b border-line px-5 py-4 sm:px-6">
              <h2 className="font-heading text-[19px] font-bold leading-6 text-ink-900">
                Listing mix
              </h2>
              <p className="mt-1 text-[13px] text-ink-500">
                Submitted inventory by review state.
              </p>
            </div>
            <div className="flex items-center gap-5 px-5 py-5 sm:px-6">
              <div
                className="status-ring"
                style={ringStyle}
                role="img"
                aria-label={`${totalSubmitted} submitted listings across review states`}
              >
                <span className="status-ring-center">
                  <strong className="font-heading text-[26px] font-bold leading-none text-ink-900 tabular-nums">
                    {totalSubmitted}
                  </strong>
                  <span className="mt-1 text-[10px] font-medium text-ink-500">
                    submitted
                  </span>
                </span>
              </div>
              <div className="min-w-0 flex-1 space-y-3">
                {statusBreakdown.map((item) => (
                  <button
                    key={item.status}
                    type="button"
                    onClick={() => onOpenQueue(item.status)}
                    className="group flex w-full items-center justify-between gap-2 text-left"
                  >
                    <span className="flex min-w-0 items-center gap-2.5">
                      <span
                        className="h-2 w-2 shrink-0 rounded-[2px]"
                        style={{ backgroundColor: item.color }}
                        aria-hidden="true"
                      />
                      <span className="truncate text-[13px] font-medium text-ink-700 group-hover:text-ink-900">
                        {item.label}
                      </span>
                    </span>
                    <span className="text-[13px] font-semibold text-ink-900 tabular-nums">
                      {item.count}
                    </span>
                  </button>
                ))}
              </div>
            </div>
          </aside>

          <section className="ops-panel ops-bookings-panel overflow-hidden rounded-2xl border border-line bg-surface xl:col-span-12">
            <div className="flex flex-wrap items-center justify-between gap-3 border-b border-line px-5 py-4 sm:px-6">
              <div>
                <h2 className="font-heading text-[19px] font-bold leading-6 text-ink-900">
                  Recent bookings
                </h2>
                <p className="mt-1 text-[13px] text-ink-500">
                  Latest reservations from this workspace.
                </p>
              </div>
              <button
                type="button"
                onClick={() => onOpenBookings()}
                className="inline-flex min-h-10 items-center gap-2 rounded-lg px-3 text-[13px] font-semibold text-route transition-colors hover:bg-blue-50"
              >
                All bookings
                <ArrowUpRight className="h-4 w-4" strokeWidth={1.8} />
              </button>
            </div>

            {recentBookings.length === 0 ? (
              <div className="p-5">
                <EmptyState
                  variant="bookings"
                  title="No bookings yet. Reservations will appear here."
                />
              </div>
            ) : (
              <div className="divide-y divide-line">
                {recentBookings.map((booking) => (
                  <button
                    key={booking.id}
                    type="button"
                    onClick={() => onOpenBookings(booking.id)}
                    className="group grid w-full grid-cols-[minmax(0,1fr)_auto] items-center gap-4 px-5 py-3.5 text-left transition-colors hover:bg-ground/70 sm:grid-cols-[minmax(0,1.3fr)_minmax(120px,0.8fr)_auto_auto] sm:px-6"
                  >
                    <span className="min-w-0">
                      <span className="block truncate text-[14px] font-semibold text-ink-900">
                        {booking.listing}
                      </span>
                      <span className="mt-1 block font-mono text-[11px] text-ink-500">
                        {formatShortRef(booking.id)}
                      </span>
                    </span>
                    <span className="hidden text-[13px] text-ink-700 sm:block">
                      {formatVehicleType(booking.vehicle)}
                    </span>
                    <span className="justify-self-end">
                      <StatusBadge status={booking.status} />
                    </span>
                    <span className="flex items-center gap-2 justify-self-end text-right">
                      <span className="text-[14px] font-semibold text-ink-900 tabular-nums">
                        {formatMoney(booking.amount_paise)}
                      </span>
                      <ChevronRight
                        className="h-4 w-4 text-ink-500 transition-transform group-hover:translate-x-0.5 group-hover:text-route"
                        strokeWidth={1.8}
                        aria-hidden="true"
                      />
                    </span>
                  </button>
                ))}
              </div>
            )}
          </section>
        </div>
      )}
    </div>
  );
}
