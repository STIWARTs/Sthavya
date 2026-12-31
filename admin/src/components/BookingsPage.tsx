import { useMemo, useState } from "react";
import { ArrowDown, ArrowUp, ArrowUpDown, Check, Copy, Download, Search } from "lucide-react";
import type { BookingStatus, DemoBooking } from "../types";
import { buildCsv, downloadCsv } from "../utils/csv";
import {
  formatMoney,
  formatShortRef,
  formatVehicleType,
} from "../utils/format";
import { EmptyState } from "./EmptyState";
import { SideDrawer } from "./FeedbackStates";
import { NumberPlate } from "./NumberPlate";
import { StatusBadge } from "./StatusBadge";

type SortKey = "ref" | "listing" | "vehicle" | "amount" | "status";
type SortDir = "asc" | "desc";

const PAGE_SIZE = 25;

const STATUS_OPTIONS: Array<{ value: BookingStatus | "ALL"; label: string }> = [
  { value: "ALL", label: "All statuses" },
  { value: "CONFIRMED", label: "Confirmed" },
  { value: "CHECKED_IN", label: "Checked in" },
  { value: "OVERTIME", label: "Overtime" },
  { value: "COMPLETED", label: "Completed" },
  { value: "CANCELLED", label: "Cancelled" },
];

export function BookingsPage({
  bookings,
  initialSelectedId = null,
  onNotify,
}: {
  bookings: DemoBooking[];
  initialSelectedId?: string | null;
  onNotify?: (message: string) => void;
}) {
  const [query, setQuery] = useState("");
  const [statusFilter, setStatusFilter] = useState<BookingStatus | "ALL">("ALL");
  const [sortKey, setSortKey] = useState<SortKey>("ref");
  const [sortDir, setSortDir] = useState<SortDir>("asc");
  const [page, setPage] = useState(1);
  const [selectedId, setSelectedId] = useState<string | null>(initialSelectedId);
  const [copiedId, setCopiedId] = useState<string | null>(null);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    const list = bookings.filter((b) => {
      if (statusFilter !== "ALL" && b.status !== statusFilter) return false;
      if (!q) return true;
      const shortRef = formatShortRef(b.id).toLowerCase();
      return (
        b.id.toLowerCase().includes(q) ||
        shortRef.includes(q) ||
        b.listing.toLowerCase().includes(q) ||
        formatVehicleType(b.vehicle).toLowerCase().includes(q) ||
        b.vehicle.toLowerCase().includes(q)
      );
    });

    return [...list].sort((a, b) => {
      let cmp = 0;
      if (sortKey === "ref") cmp = a.id.localeCompare(b.id);
      else if (sortKey === "listing") cmp = a.listing.localeCompare(b.listing);
      else if (sortKey === "vehicle") cmp = a.vehicle.localeCompare(b.vehicle);
      else if (sortKey === "amount") cmp = a.amount_paise - b.amount_paise;
      else if (sortKey === "status") cmp = a.status.localeCompare(b.status);
      return sortDir === "asc" ? cmp : -cmp;
    });
  }, [bookings, query, statusFilter, sortKey, sortDir]);

  const totalPages = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const safePage = Math.min(page, totalPages);
  const pageRows = filtered.slice(
    (safePage - 1) * PAGE_SIZE,
    safePage * PAGE_SIZE,
  );

  const selected = bookings.find((b) => b.id === selectedId) ?? null;

  function toggleSort(key: SortKey) {
    if (sortKey === key) {
      setSortDir((d) => (d === "asc" ? "desc" : "asc"));
    } else {
      setSortKey(key);
      setSortDir("asc");
    }
    setPage(1);
  }

  function renderSortIcon(key: SortKey) {
    if (sortKey !== key) {
      return <ArrowUpDown className="h-3.5 w-3.5 opacity-50" strokeWidth={1.75} />;
    }
    return sortDir === "asc" ? (
      <ArrowUp className="h-3.5 w-3.5 text-primary" strokeWidth={1.75} />
    ) : (
      <ArrowDown className="h-3.5 w-3.5 text-primary" strokeWidth={1.75} />
    );
  }

  function handleExportCsv() {
    const csv = buildCsv(
      ["Reference", "Booking ID", "Parking space", "Vehicle", "Plate", "Status", "Amount (INR)"],
      filtered.map((b) => [
        formatShortRef(b.id),
        b.id,
        b.listing,
        formatVehicleType(b.vehicle),
        b.plate_number ?? "",
        b.status,
        (b.amount_paise / 100).toFixed(2),
      ]),
    );
    downloadCsv("sthavya-bookings.csv", csv);
    onNotify?.(`Exported ${filtered.length} bookings`);
  }

  async function copyRef(id: string) {
    try {
      await navigator.clipboard.writeText(id);
      setCopiedId(id);
      onNotify?.("Reference copied");
      window.setTimeout(() => setCopiedId(null), 1800);
    } catch {
      // Clipboard unavailable in restricted contexts
    }
  }

  return (
    <div className="flex w-full flex-col gap-4">
      {/* Single toolbar row: search, status filter, CSV export */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex flex-1 flex-wrap items-center gap-2">
          <div className="relative w-full sm:w-72">
            <Search
              className="pointer-events-none absolute top-1/2 left-2.5 h-4 w-4 -translate-y-1/2 text-muted-foreground"
              strokeWidth={1.75}
              aria-hidden="true"
            />
            <input
              type="search"
              value={query}
              onChange={(e) => {
                setQuery(e.target.value);
                setPage(1);
              }}
              placeholder="Search ref, space, or vehicle..."
              aria-label="Search bookings"
              className="h-9 w-full rounded-[8px] border border-input bg-card pr-3 pl-8 text-[13px] text-foreground placeholder:text-muted-foreground focus:border-ring focus:outline-none"
            />
          </div>

          <select
            aria-label="Filter bookings by status"
            value={statusFilter}
            onChange={(e) => {
              setStatusFilter(e.target.value as BookingStatus | "ALL");
              setPage(1);
            }}
            className="h-9 rounded-[8px] border border-input bg-card px-2.5 text-[13px] font-medium text-foreground focus:border-ring focus:outline-none"
          >
            {STATUS_OPTIONS.map((opt) => (
              <option key={opt.value} value={opt.value}>
                {opt.label}
              </option>
            ))}
          </select>
        </div>

        <button
          type="button"
          onClick={handleExportCsv}
          disabled={filtered.length === 0}
          className="inline-flex h-9 items-center gap-1.5 rounded-[8px] border border-border bg-card px-3 text-[13px] font-medium text-foreground transition-colors hover:bg-accent disabled:cursor-not-allowed disabled:opacity-50"
        >
          <Download className="h-4 w-4" strokeWidth={1.75} />
          Export CSV
        </button>
      </div>

      {filtered.length === 0 ? (
        <EmptyState
          variant="bookings"
          title={
            query.trim() || statusFilter !== "ALL"
              ? "No bookings match these filters."
              : "No bookings yet. They appear once a customer reserves an approved space."
          }
          action={
            query.trim() || statusFilter !== "ALL" ? (
              <button
                type="button"
                onClick={() => {
                  setQuery("");
                  setStatusFilter("ALL");
                  setPage(1);
                }}
                className="inline-flex h-9 items-center rounded-[8px] border border-border bg-card px-3 text-[13px] font-medium text-foreground hover:bg-accent"
              >
                Clear filters
              </button>
            ) : undefined
          }
        />
      ) : (
        <div className="overflow-hidden rounded-[12px] border border-border bg-card">
          <div className="max-h-[calc(100vh-220px)] overflow-auto">
            <table className="w-full min-w-[640px] border-collapse text-left text-[13px]">
              <thead className="sticky top-0 z-10 border-b border-border bg-card text-muted-foreground">
                <tr>
                  <th className="px-4 py-2.5 font-medium">
                    <button
                      type="button"
                      onClick={() => toggleSort("ref")}
                      className="inline-flex items-center gap-1 hover:text-foreground"
                    >
                      Ref {renderSortIcon("ref")}
                    </button>
                  </th>
                  <th className="px-4 py-2.5 font-medium">
                    <button
                      type="button"
                      onClick={() => toggleSort("listing")}
                      className="inline-flex items-center gap-1 hover:text-foreground"
                    >
                      Space {renderSortIcon("listing")}
                    </button>
                  </th>
                  <th className="px-4 py-2.5 font-medium">
                    <button
                      type="button"
                      onClick={() => toggleSort("vehicle")}
                      className="inline-flex items-center gap-1 hover:text-foreground"
                    >
                      Vehicle {renderSortIcon("vehicle")}
                    </button>
                  </th>
                  <th className="px-4 py-2.5 text-right font-medium">
                    <button
                      type="button"
                      onClick={() => toggleSort("amount")}
                      className="inline-flex items-center gap-1 hover:text-foreground"
                    >
                      Amount {renderSortIcon("amount")}
                    </button>
                  </th>
                  <th className="px-4 py-2.5 font-medium">
                    <button
                      type="button"
                      onClick={() => toggleSort("status")}
                      className="inline-flex items-center gap-1 hover:text-foreground"
                    >
                      Status {renderSortIcon("status")}
                    </button>
                  </th>
                </tr>
              </thead>
              <tbody className="divide-y divide-border text-foreground">
                {pageRows.map((booking) => {
                  const shortRef = formatShortRef(booking.id);
                  const isSelected = selected?.id === booking.id;
                  return (
                    <tr
                      key={booking.id}
                      tabIndex={0}
                      onClick={() => setSelectedId(booking.id)}
                      onKeyDown={(e) => {
                        if (e.key === "Enter" || e.key === " ") {
                          e.preventDefault();
                          setSelectedId(booking.id);
                        }
                      }}
                      className={`h-12 cursor-pointer transition-colors hover:bg-accent ${
                        isSelected ? "bg-primary-soft/60" : ""
                      }`}
                    >
                      <td className="px-4 py-2">
                        <div className="inline-flex items-center gap-1.5">
                          <span className="font-mono text-[12px] font-medium tabular-nums">
                            {shortRef}
                          </span>
                          <button
                            type="button"
                            aria-label={`Copy booking reference ${shortRef}`}
                            onClick={(e) => {
                              e.stopPropagation();
                              void copyRef(booking.id);
                            }}
                            className="inline-flex h-7 w-7 items-center justify-center rounded-[6px] text-muted-foreground hover:bg-muted hover:text-foreground"
                          >
                            {copiedId === booking.id ? (
                              <Check
                                className="h-3.5 w-3.5 text-success"
                                strokeWidth={1.75}
                              />
                            ) : (
                              <Copy className="h-3.5 w-3.5" strokeWidth={1.75} />
                            )}
                          </button>
                        </div>
                      </td>
                      <td className="max-w-[280px] truncate px-4 py-2 font-medium">
                        {booking.listing}
                      </td>
                      <td className="px-4 py-2">
                        <div className="flex items-center gap-2">
                          <span>{formatVehicleType(booking.vehicle)}</span>
                          <NumberPlate plate={booking.plate_number} />
                        </div>
                      </td>
                      <td className="px-4 py-2 text-right font-semibold tabular-nums">
                        {formatMoney(booking.amount_paise)}
                      </td>
                      <td className="px-4 py-2">
                        <StatusBadge status={booking.status} />
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>

          <div className="flex items-center justify-between gap-3 border-t border-border px-4 py-2.5 text-[12px] text-muted-foreground">
            <span className="tabular-nums">
              Showing {(safePage - 1) * PAGE_SIZE + 1}–
              {Math.min(safePage * PAGE_SIZE, filtered.length)} of{" "}
              {filtered.length}
            </span>
            <div className="flex items-center gap-2">
              <button
                type="button"
                disabled={safePage <= 1}
                onClick={() => setPage((p) => Math.max(1, p - 1))}
                className="inline-flex h-8 items-center rounded-[8px] border border-border bg-card px-2.5 font-medium text-foreground hover:bg-accent disabled:opacity-40"
              >
                Previous
              </button>
              <span className="tabular-nums">
                Page {safePage} of {totalPages}
              </span>
              <button
                type="button"
                disabled={safePage >= totalPages}
                onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
                className="inline-flex h-8 items-center rounded-[8px] border border-border bg-card px-2.5 font-medium text-foreground hover:bg-accent disabled:opacity-40"
              >
                Next
              </button>
            </div>
          </div>
        </div>
      )}

      <SideDrawer
        open={selected !== null}
        title={selected ? formatShortRef(selected.id) : "Booking"}
        onClose={() => setSelectedId(null)}
      >
        {selected && (
          <div className="space-y-5 text-sm">
            <div className="flex items-center justify-between gap-3">
              <StatusBadge status={selected.status} />
              <span className="font-heading text-[24px] font-bold text-foreground tabular-nums">
                {formatMoney(selected.amount_paise)}
              </span>
            </div>

            <dl className="divide-y divide-border rounded-[12px] border border-border bg-card">
              <div className="flex items-start justify-between gap-4 px-4 py-3">
                <dt className="text-[13px] font-medium text-muted-foreground">
                  Booking ID
                </dt>
                <dd className="flex items-center gap-1.5 break-all text-right font-mono text-[12px] text-foreground">
                  <span>{selected.id}</span>
                  <button
                    type="button"
                    aria-label="Copy full booking ID"
                    onClick={() => void copyRef(selected.id)}
                    className="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-[6px] text-muted-foreground hover:bg-muted hover:text-foreground"
                  >
                    <Copy className="h-3.5 w-3.5" strokeWidth={1.75} />
                  </button>
                </dd>
              </div>
              <div className="flex items-center justify-between gap-4 px-4 py-3">
                <dt className="text-[13px] font-medium text-muted-foreground">
                  Parking space
                </dt>
                <dd className="text-right font-medium text-foreground">
                  {selected.listing}
                </dd>
              </div>
              <div className="flex items-center justify-between gap-4 px-4 py-3">
                <dt className="text-[13px] font-medium text-muted-foreground">
                  Vehicle
                </dt>
                <dd className="flex items-center gap-2 text-right text-foreground">
                  <span>{formatVehicleType(selected.vehicle)}</span>
                  <NumberPlate plate={selected.plate_number} />
                </dd>
              </div>
              <div className="flex items-center justify-between gap-4 px-4 py-3">
                <dt className="text-[13px] font-medium text-muted-foreground">
                  Amount
                </dt>
                <dd className="text-right font-semibold text-foreground tabular-nums">
                  {formatMoney(selected.amount_paise)}
                </dd>
              </div>
            </dl>

            <p className="text-[12px] text-muted-foreground">
              Demo data record. Driver details, start/end times, and timeline
              appear when returned by the API.
            </p>
          </div>
        )}
      </SideDrawer>
    </div>
  );
}
