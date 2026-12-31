import { useMemo, useState } from "react";
import {
  AlertTriangle,
  ArrowRight,
  CalendarDays,
  Car,
  CheckCircle2,
  CircleCheck,
  ClipboardCheck,
  Flag,
  Image as ImageIcon,
  MapPin,
  Search,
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
import { CountUp } from "./CountUp";
import { EmptyState } from "./EmptyState";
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

function getTodayLabel(): string {
  return new Intl.DateTimeFormat("en-US", {
    month: "short",
    day: "numeric",
    year: "numeric",
    timeZone: "Asia/Kolkata",
  }).format(new Date());
}

const WEEK_LABELS = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];

function BookingsTrendChart({ total }: { total: number }) {
  // Deterministic illustrative curve scaled gently so the chart stays empty/honest
  // when total === 0 and never pretends to be historical live data.
  const values = total > 0 ? [0, 1, 0, 1, 0, Math.max(1, total), 0] : [0, 0, 0, 0, 0, 0, 0];
  const maxVal = Math.max(4, ...values);
  const W = 420;
  const H = 160;
  const padL = 28;
  const padR = 16;
  const padT = 14;
  const padB = 26;
  const plotW = W - padL - padR;
  const plotH = H - padT - padB;
  const stepX = plotW / (values.length - 1);

  const points = values.map((v, i) => ({
    x: padL + i * stepX,
    y: padT + plotH - (v / maxVal) * plotH,
    v,
  }));

  const linePath = points
    .map((p, i) => {
      if (i === 0) return `M ${p.x} ${p.y}`;
      const prev = points[i - 1];
      const cx = (prev.x + p.x) / 2;
      return `C ${cx} ${prev.y}, ${cx} ${p.y}, ${p.x} ${p.y}`;
    })
    .join(" ");

  return (
    <svg
      viewBox={`0 0 ${W} ${H}`}
      role="img"
      aria-label="Illustrative 7-day bookings trend"
      className="h-[176px] w-full"
    >
      {/* Horizontal gridlines & Y ticks */}
      {[0, 1, 2, 3, 4].map((tick) => {
        const y = padT + plotH - (tick / 4) * plotH;
        return (
          <g key={tick}>
            <line
              x1={padL}
              y1={y}
              x2={W - padR}
              y2={y}
              stroke="var(--border)"
              strokeWidth="1"
            />
            <text
              x={padL - 8}
              y={y + 4}
              textAnchor="end"
              fontSize="10"
              fill="var(--muted-foreground)"
            >
              {tick}
            </text>
          </g>
        );
      })}

      {/* Subtle vertical bars behind curve */}
      {points.map((p, i) =>
        p.v > 0 ? (
          <rect
            key={`bar-${i}`}
            x={p.x - 16}
            y={p.y}
            width={32}
            height={Math.max(0, padT + plotH - p.y)}
            rx={4}
            fill="var(--primary-soft)"
          />
        ) : null,
      )}

      {/* Smooth curve */}
      <path
        d={linePath}
        fill="none"
        stroke="var(--primary)"
        strokeWidth="2"
      />

      {/* Data points & X labels */}
      {points.map((p, i) => (
        <g key={`pt-${i}`}>
          <circle
            cx={p.x}
            cy={p.y}
            r={3.5}
            fill="var(--card)"
            stroke="var(--primary)"
            strokeWidth="2"
          />
          <text
            x={p.x}
            y={H - 6}
            textAnchor="middle"
            fontSize="11"
            fill="var(--muted-foreground)"
          >
            {WEEK_LABELS[i]}
          </text>
        </g>
      ))}
    </svg>
  );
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
  const [bookingSearch, setBookingSearch] = useState("");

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

  // Today: active vs upcoming bookings from existing status values
  const activeBookings = bookings.filter(
    (b) => b.status === "CHECKED_IN" || b.status === "OVERTIME",
  );
  const upcomingBookings = bookings.filter((b) => b.status === "CONFIRMED");

  // Top 5 localities + "Other localities" so total always matches submittedListings.length
  const localityBars = useMemo(() => {
    const counts = new Map<string, number>();
    for (const listing of submittedListings) {
      const loc = (listing.locality ?? "Unspecified").trim() || "Unspecified";
      counts.set(loc, (counts.get(loc) ?? 0) + 1);
    }
    const sorted = Array.from(counts.entries())
      .map(([locality, count]) => ({ locality, count }))
      .sort((a, b) => b.count - a.count);

    if (sorted.length <= 6) return sorted;

    const topFive = sorted.slice(0, 5);
    const otherCount = sorted
      .slice(5)
      .reduce((sum, item) => sum + item.count, 0);
    return [...topFive, { locality: "Other localities", count: otherCount }];
  }, [submittedListings]);

  const maxLocalityCount = Math.max(
    1,
    ...localityBars.map((item) => item.count),
  );

  // Recent bookings filtered by inline search
  const recentBookings = useMemo(() => {
    const q = bookingSearch.trim().toLowerCase();
    const list = q
      ? bookings.filter(
          (b) =>
            formatShortRef(b.id).toLowerCase().includes(q) ||
            b.listing.toLowerCase().includes(q) ||
            formatVehicleType(b.vehicle).toLowerCase().includes(q),
        )
      : bookings;
    return list.slice(0, 6);
  }, [bookings, bookingSearch]);

  const todayLabel = useMemo(() => getTodayLabel(), []);

  return (
    <div className="flex w-full flex-col gap-5">
      <PageHeader
        title="Overview"
        toolbar={
          <>
            <span className="inline-flex h-9 items-center gap-2 rounded-[8px] border border-border bg-card px-3 text-[13px] font-medium text-foreground">
              <CalendarDays
                className="h-4 w-4 text-muted-foreground"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              Today: {todayLabel}
            </span>
            <button
              type="button"
              onClick={() => onOpenQueue("PENDING")}
              className="inline-flex h-9 items-center gap-1.5 rounded-[8px] border border-border bg-card px-3 text-[13px] font-medium text-foreground transition-colors hover:bg-accent"
            >
              Review queue
              <ArrowRight className="h-3.5 w-3.5" strokeWidth={1.75} />
            </button>
          </>
        }
      />

      {error && <ErrorState message={error} onRetry={onRetry} />}

      {/* 4 KPI cards with icon badge and status pill */}
      <section
        aria-label="Key counts"
        className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4"
      >
        {/* Pending review */}
        <button
          type="button"
          onClick={() => onOpenQueue("PENDING")}
          className={`group flex flex-col justify-between gap-3 rounded-[12px] border border-border bg-card p-4 text-left transition-colors hover:bg-accent/60 ${
            pendingListings.length > 0 ? "border-l-[3px] border-l-signal" : ""
          }`}
        >
          <div className="flex items-start justify-between gap-3">
            <div>
              <span className="block text-[13px] font-medium text-muted-foreground">
                Pending review
              </span>
              <span
                className={`mt-1 block font-heading text-[28px] font-bold leading-8 tabular-nums ${
                  !loading && pendingListings.length === 0
                    ? "text-muted-foreground"
                    : "text-foreground"
                }`}
              >
                {loading ? "—" : <CountUp value={pendingListings.length} sessionKey="kpi-pending" />}
              </span>
            </div>
            <span className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-[10px] bg-muted text-muted-foreground">
              <ClipboardCheck className="h-[18px] w-[18px]" strokeWidth={1.75} />
            </span>
          </div>
          <span
            className={`inline-flex w-fit items-center gap-1 rounded-full px-2 py-0.5 text-[12px] font-medium ${
              pendingListings.length > 0
                ? "bg-warning-bg text-warning"
                : "bg-neutral-bg text-neutral"
            }`}
          >
            {pendingListings.length > 0 ? (
              <AlertTriangle className="h-3.5 w-3.5" strokeWidth={1.75} />
            ) : (
              <CheckCircle2 className="h-3.5 w-3.5" strokeWidth={1.75} />
            )}
            {pendingListings.length > 0 ? "Needs review" : "All caught up"}
          </span>
        </button>

        {/* Open reports */}
        <button
          type="button"
          onClick={() => onOpenReports()}
          className={`group flex flex-col justify-between gap-3 rounded-[12px] border border-border bg-card p-4 text-left transition-colors hover:bg-accent/60 ${
            openReports.length > 0 ? "border-l-[3px] border-l-signal" : ""
          }`}
        >
          <div className="flex items-start justify-between gap-3">
            <div>
              <span className="block text-[13px] font-medium text-muted-foreground">
                Open reports
              </span>
              <span
                className={`mt-1 block font-heading text-[28px] font-bold leading-8 tabular-nums ${
                  !loading && openReports.length === 0
                    ? "text-muted-foreground"
                    : "text-foreground"
                }`}
              >
                {loading ? "—" : <CountUp value={openReports.length} sessionKey="kpi-reports" />}
              </span>
            </div>
            <span
              className={`inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-[10px] ${
                openReports.length > 0
                  ? "bg-warning-bg text-warning"
                  : "bg-muted text-muted-foreground"
              }`}
            >
              <Flag className="h-[18px] w-[18px]" strokeWidth={1.75} />
            </span>
          </div>
          <span
            className={`inline-flex w-fit items-center gap-1 rounded-full px-2 py-0.5 text-[12px] font-medium ${
              openReports.length > 0
                ? "bg-warning-bg text-warning"
                : "bg-neutral-bg text-neutral"
            }`}
          >
            {openReports.length > 0 ? (
              <AlertTriangle className="h-3.5 w-3.5" strokeWidth={1.75} />
            ) : (
              <CheckCircle2 className="h-3.5 w-3.5" strokeWidth={1.75} />
            )}
            {openReports.length > 0 ? "Requires action" : "All clear"}
          </span>
        </button>

        {/* Bookings */}
        <button
          type="button"
          onClick={() => onOpenBookings()}
          className="group flex flex-col justify-between gap-3 rounded-[12px] border border-border bg-card p-4 text-left transition-colors hover:bg-accent/60"
        >
          <div className="flex items-start justify-between gap-3">
            <div>
              <span className="block text-[13px] font-medium text-muted-foreground">
                Bookings
              </span>
              <span
                className={`mt-1 block font-heading text-[28px] font-bold leading-8 tabular-nums ${
                  !loading && bookings.length === 0
                    ? "text-muted-foreground"
                    : "text-foreground"
                }`}
              >
                {loading ? "—" : <CountUp value={bookings.length} sessionKey="kpi-bookings" />}
              </span>
            </div>
            <span className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-[10px] bg-primary-soft text-primary">
              <CalendarDays className="h-[18px] w-[18px]" strokeWidth={1.75} />
            </span>
          </div>
          <span className="inline-flex w-fit items-center gap-1 rounded-full bg-neutral-bg px-2 py-0.5 text-[12px] font-medium text-neutral">
            Demo dataset
          </span>
        </button>

        {/* Approved bays */}
        <button
          type="button"
          onClick={() => onOpenQueue("APPROVED")}
          className="group flex flex-col justify-between gap-3 rounded-[12px] border border-border bg-card p-4 text-left transition-colors hover:bg-accent/60"
        >
          <div className="flex items-start justify-between gap-3">
            <div>
              <span className="block text-[13px] font-medium text-muted-foreground">
                Approved bays
              </span>
              <span
                className={`mt-1 block font-heading text-[28px] font-bold leading-8 tabular-nums ${
                  !loading && approvedCount === 0
                    ? "text-muted-foreground"
                    : "text-foreground"
                }`}
              >
                {loading ? "—" : <CountUp value={approvedCount} sessionKey="kpi-approved" />}
              </span>
            </div>
            <span className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-[10px] bg-success-bg text-success">
              <MapPin className="h-[18px] w-[18px]" strokeWidth={1.75} />
            </span>
          </div>
          <span className="inline-flex w-fit items-center gap-1 rounded-full bg-success-bg px-2 py-0.5 text-[12px] font-medium text-success">
            <CircleCheck className="h-3.5 w-3.5" strokeWidth={1.75} />
            Active spaces
          </span>
        </button>
      </section>

      {loading ? (
        <LoadingSkeleton rows={4} />
      ) : (
        <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
          {/* Needs attention */}
          <section className="overflow-hidden rounded-[12px] border border-border bg-card">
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
              <div className="divide-y divide-border p-3 space-y-2">
                {pendingListings.map((listing) => (
                  <div
                    key={listing.id}
                    className="flex flex-wrap items-center justify-between gap-3 rounded-[10px] border border-border bg-muted/40 p-3"
                  >
                    <div className="flex min-w-0 flex-1 items-start gap-3">
                      <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-[8px] border border-border bg-card text-muted-foreground">
                        <ImageIcon className="h-4 w-4" strokeWidth={1.75} />
                      </span>
                      <div className="min-w-0">
                        <p className="truncate text-[14px] font-semibold text-foreground">
                          {listing.title ?? "Untitled listing"}
                        </p>
                        <p className="truncate text-[12px] text-muted-foreground tabular-nums">
                          {listing.locality ?? "Locality not set"} · Waiting{" "}
                          {formatWaitDuration(listing.created_at)}
                        </p>
                        <button
                          type="button"
                          onClick={() => onOpenQueue("PENDING", listing.id)}
                          className="mt-2 inline-flex h-8 items-center rounded-[8px] border border-border bg-card px-2.5 text-[12px] font-medium text-foreground hover:bg-accent"
                        >
                          Review listing
                        </button>
                      </div>
                    </div>
                    <StatusBadge status={listing.status} />
                  </div>
                ))}

                {openReports.map((report) => (
                  <div
                    key={report.id}
                    className="flex flex-wrap items-center justify-between gap-3 rounded-[10px] border border-border bg-warning-bg/50 p-3"
                  >
                    <div className="flex min-w-0 flex-1 items-start gap-3">
                      <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-[8px] bg-warning-bg text-warning">
                        <Flag className="h-4 w-4" strokeWidth={1.75} />
                      </span>
                      <div className="min-w-0">
                        <p className="truncate text-[14px] font-semibold text-foreground">
                          {report.listing_title}
                        </p>
                        <p className="text-[12px] text-muted-foreground">
                          {report.reason}
                        </p>
                        <div className="mt-2 flex flex-wrap items-center gap-2">
                          <button
                            type="button"
                            onClick={() => onOpenReports(report.id)}
                            className="inline-flex h-8 items-center rounded-[8px] border border-border bg-card px-2.5 text-[12px] font-medium text-foreground hover:bg-accent"
                          >
                            View report
                          </button>
                        </div>
                      </div>
                    </div>
                    <StatusBadge status={report.status} />
                  </div>
                ))}
              </div>
            )}
          </section>

          {/* Today */}
          <section className="overflow-hidden rounded-[12px] border border-border bg-card">
            <div className="flex flex-wrap items-center justify-between gap-2 border-b border-border px-4 py-3">
              <h2 className="text-[16px] font-semibold text-foreground">
                Today
              </h2>
              <span className="text-[12px] text-muted-foreground tabular-nums">
                Active now: <strong className="text-foreground">{activeBookings.length}</strong>{" "}
                <span className="mx-1">|</span>
                Upcoming: <strong className="text-foreground">{upcomingBookings.length}</strong>
              </span>
            </div>

            <div className="p-3">
              {activeBookings.length === 0 && upcomingBookings.length === 0 ? (
                <p className="px-2 py-8 text-center text-[13px] text-muted-foreground">
                  No active or upcoming bookings.
                </p>
              ) : (
                <div className="space-y-2.5">
                  {[...activeBookings, ...upcomingBookings]
                    .slice(0, 3)
                    .map((booking) => (
                      <button
                        key={booking.id}
                        type="button"
                        onClick={() => onOpenBookings(booking.id)}
                        className="flex w-full items-center justify-between gap-4 rounded-[10px] border border-border bg-background/60 p-3.5 text-left transition-colors hover:bg-accent"
                      >
                        <div className="min-w-0">
                          <p className="truncate text-[14px] font-semibold text-foreground">
                            {booking.listing}
                          </p>
                          <p className="mt-0.5 text-[12px] text-muted-foreground">
                            {booking.status === "CONFIRMED"
                              ? "Upcoming"
                              : "Active now"}
                          </p>
                          <p className="mt-2 inline-flex items-center gap-1.5 text-[12px] font-medium text-muted-foreground">
                            <Car className="h-3.5 w-3.5" strokeWidth={1.75} />
                            {formatVehicleType(booking.vehicle)}
                          </p>
                        </div>

                        <div className="flex shrink-0 flex-col items-end gap-1.5 text-right">
                          <StatusBadge status={booking.status} />
                          <span className="font-mono text-[12px] text-muted-foreground tabular-nums">
                            {formatShortRef(booking.id)}
                          </span>
                          <span className="text-[13px] font-semibold text-foreground tabular-nums">
                            {formatMoney(booking.amount_paise)}
                          </span>
                        </div>
                      </button>
                    ))}
                </div>
              )}
            </div>
          </section>

          {/* Bookings trend (last 7 days) */}
          <section className="flex flex-col overflow-hidden rounded-[12px] border border-border bg-card">
            <div className="flex flex-wrap items-start justify-between gap-2 border-b border-border px-4 py-3">
              <div>
                <h2 className="text-[16px] font-semibold text-foreground">
                  Bookings trend (last 7 days)
                </h2>
                <p className="text-[12px] text-muted-foreground tabular-nums">
                  {bookings.length} total{" "}
                  {bookings.length === 1 ? "booking" : "bookings"}
                </p>
              </div>
              <span className="rounded-full bg-neutral-bg px-2.5 py-0.5 text-[12px] font-medium text-neutral">
                Demo data
              </span>
            </div>

            <div className="flex flex-1 flex-col justify-between p-4">
              <BookingsTrendChart total={bookings.length} />
              <div className="mt-2 flex items-center justify-between gap-2">
                <span className="text-[12px] text-muted-foreground">
                  Illustrative distribution (no daily timestamps in demo data)
                </span>
                <button
                  type="button"
                  onClick={() => onOpenBookings()}
                  className="inline-flex h-8 shrink-0 items-center gap-1.5 rounded-[8px] border border-border bg-card px-3 text-[12px] font-medium text-foreground transition-colors hover:bg-accent"
                >
                  View all bookings
                  <ArrowRight className="h-3.5 w-3.5" strokeWidth={1.75} />
                </button>
              </div>
            </div>
          </section>

          {/* Listings by locality (top 5 + Other localities so total matches exactly) */}
          <section className="overflow-hidden rounded-[12px] border border-border bg-card">
            <div className="flex flex-wrap items-start justify-between gap-2 border-b border-border px-4 py-3">
              <div>
                <h2 className="text-[16px] font-semibold text-foreground">
                  Listings by locality
                </h2>
                <p className="text-[12px] text-muted-foreground tabular-nums">
                  {submittedListings.length} submitted{" "}
                  {submittedListings.length === 1 ? "space" : "spaces"}
                </p>
              </div>
            </div>

            <div className="p-4">
              {localityBars.length === 0 ? (
                <p className="py-10 text-center text-[13px] text-muted-foreground">
                  No submitted listings yet.
                </p>
              ) : (
                <div
                  className="space-y-3"
                  role="list"
                  aria-label="Listings by locality"
                >
                  {localityBars.map((item) => {
                    const widthPct = Math.max(
                      6,
                      Math.round((item.count / maxLocalityCount) * 100),
                    );
                    return (
                      <div key={item.locality} role="listitem" className="space-y-1.5">
                        <div className="flex items-center justify-between gap-2 text-[13px]">
                          <span className="flex min-w-0 items-center gap-1.5 font-medium text-foreground">
                            <MapPin
                              className="h-3.5 w-3.5 shrink-0 text-muted-foreground"
                              strokeWidth={1.75}
                            />
                            <span className="truncate">{item.locality}</span>
                          </span>
                          <span className="shrink-0 font-semibold text-foreground tabular-nums">
                            {item.count} {item.count === 1 ? "bay" : "bays"}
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
          <section className="overflow-hidden rounded-[12px] border border-border bg-card lg:col-span-2">
            <div className="flex flex-wrap items-center justify-between gap-3 border-b border-border px-4 py-3">
              <h2 className="text-[16px] font-semibold text-foreground">
                Recent bookings
              </h2>
              <div className="flex items-center gap-2">
                <div className="relative w-44 sm:w-56">
                  <Search
                    className="pointer-events-none absolute top-1/2 left-2.5 h-3.5 w-3.5 -translate-y-1/2 text-muted-foreground"
                    strokeWidth={1.75}
                    aria-hidden="true"
                  />
                  <input
                    type="search"
                    value={bookingSearch}
                    onChange={(e) => setBookingSearch(e.target.value)}
                    placeholder="Search"
                    aria-label="Search recent bookings"
                    className="h-8 w-full rounded-[8px] border border-input bg-background pr-2.5 pl-8 text-[12px] text-foreground placeholder:text-muted-foreground focus:border-ring focus:outline-none"
                  />
                </div>
                <button
                  type="button"
                  onClick={() => onOpenBookings()}
                  className="inline-flex h-8 shrink-0 items-center gap-1 rounded-[8px] border border-border bg-card px-3 text-[12px] font-medium text-foreground hover:bg-accent"
                >
                  All bookings
                  <ArrowRight className="h-3.5 w-3.5" strokeWidth={1.75} />
                </button>
              </div>
            </div>

            {recentBookings.length === 0 ? (
              <div className="p-4">
                <EmptyState
                  variant="bookings"
                  title={
                    bookingSearch.trim()
                      ? "No bookings match this search."
                      : "No bookings yet. Reservations will appear here."
                  }
                />
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full min-w-[600px] border-collapse text-left text-[13px]">
                  <thead className="border-b border-border bg-muted/40 text-muted-foreground">
                    <tr>
                      <th className="px-4 py-2.5 font-medium">Reference ID</th>
                      <th className="px-4 py-2.5 font-medium">Space / location</th>
                      <th className="px-4 py-2.5 font-medium">Vehicle type</th>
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
                        <td className="px-4 py-3 font-mono text-[12px] font-medium text-foreground tabular-nums">
                          {formatShortRef(booking.id)}
                        </td>
                        <td className="max-w-[300px] truncate px-4 py-3 font-medium text-foreground">
                          {booking.listing}
                        </td>
                        <td className="px-4 py-3 text-muted-foreground">
                          <span className="inline-flex items-center gap-1.5">
                            <Car className="h-3.5 w-3.5" strokeWidth={1.75} />
                            {formatVehicleType(booking.vehicle)}
                          </span>
                        </td>
                        <td className="px-4 py-3 text-right font-semibold text-foreground tabular-nums">
                          {formatMoney(booking.amount_paise)}
                        </td>
                        <td className="px-4 py-3">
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
