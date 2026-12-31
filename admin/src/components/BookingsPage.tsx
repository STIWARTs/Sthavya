import { useMemo, useState } from "react";
import { Check, Copy } from "lucide-react";
import type { DemoBooking } from "../types";
import {
  formatMoney,
  formatShortRef,
  formatVehicleType,
} from "../utils/format";
import { EmptyState } from "./EmptyState";
import { GlobalSearchInput, SideDrawer } from "./FeedbackStates";
import { NumberPlate } from "./NumberPlate";
import { StatusBadge } from "./StatusBadge";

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
  const [selectedId, setSelectedId] = useState<string | null>(
    initialSelectedId,
  );
  const [copiedId, setCopiedId] = useState<string | null>(null);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return bookings;
    return bookings.filter((b) => {
      const shortRef = formatShortRef(b.id).toLowerCase();
      return (
        b.id.toLowerCase().includes(q) ||
        shortRef.includes(q) ||
        b.listing.toLowerCase().includes(q) ||
        formatVehicleType(b.vehicle).toLowerCase().includes(q) ||
        b.vehicle.toLowerCase().includes(q)
      );
    });
  }, [bookings, query]);

  const selected = bookings.find((b) => b.id === selectedId) ?? null;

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
    <div className="ops-page bookings-page mx-auto flex w-full max-w-[1440px] flex-col gap-6">
      <header className="ops-page-header flex flex-wrap items-center justify-between gap-4">
        <div>
          <p className="mb-1 text-[12px] font-semibold text-route">
            Reservation ledger
          </p>
          <h1 className="font-heading text-2xl font-bold leading-8 text-ink-900">
            Bookings
          </h1>
          <p className="mt-1 text-sm text-ink-700">
            Read-only view of reservations.
          </p>
        </div>
        <GlobalSearchInput
          value={query}
          onChange={setQuery}
          placeholder="Search by reference, space, or vehicle"
          ariaLabel="Search bookings"
        />
      </header>

      {filtered.length === 0 ? (
        <EmptyState
          variant="bookings"
          title={
            query.trim()
              ? "No bookings match this search."
              : "No bookings yet. They appear once a customer reserves an approved space."
          }
        />
      ) : (
        <div className="ops-table-wrap">
          <table className="ops-table min-w-[640px]">
            <thead className="sticky top-0 border-b border-line bg-surface">
              <tr className="text-[13px] font-medium leading-[18px] text-ink-700">
                <th className="px-4 py-3 font-medium">Reference</th>
                <th className="px-4 py-3 font-medium">Parking space</th>
                <th className="px-4 py-3 font-medium">Vehicle</th>
                <th className="px-4 py-3 font-medium">Status</th>
                <th className="px-4 py-3 text-right font-medium">Amount</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-line text-sm text-ink-900">
              {filtered.map((booking) => {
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
                    className={`h-[52px] cursor-pointer transition ${
                      isSelected ? "is-selected" : ""
                    }`}
                  >
                    <td className="px-4 py-2">
                      <div className="inline-flex items-center gap-1.5">
                        <span className="font-mono text-[13px] font-medium text-ink-900">
                          {shortRef}
                        </span>
                        <button
                          type="button"
                          aria-label={`Copy booking reference ${shortRef}`}
                          onClick={(e) => {
                            e.stopPropagation();
                            void copyRef(booking.id);
                          }}
                          className="inline-flex h-7 w-7 items-center justify-center rounded-[6px] text-ink-500 hover:bg-ground hover:text-ink-900"
                        >
                          {copiedId === booking.id ? (
                            <Check
                              className="h-3.5 w-3.5 text-success-fg"
                              strokeWidth={1.75}
                            />
                          ) : (
                            <Copy className="h-3.5 w-3.5" strokeWidth={1.75} />
                          )}
                        </button>
                      </div>
                    </td>
                    <td className="px-4 py-2 font-medium text-ink-900">
                      {booking.listing}
                    </td>
                    <td className="px-4 py-2">
                      <div className="flex items-center gap-2">
                        <span>{formatVehicleType(booking.vehicle)}</span>
                        <NumberPlate plate={booking.plate_number} />
                      </div>
                    </td>
                    <td className="px-4 py-2">
                      <StatusBadge status={booking.status} />
                    </td>
                    <td className="px-4 py-2 text-right font-semibold tabular-nums">
                      {formatMoney(booking.amount_paise)}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}

      <SideDrawer
        open={selected !== null}
        title={selected ? formatShortRef(selected.id) : "Booking"}
        onClose={() => setSelectedId(null)}
      >
        {selected && (
          <div className="space-y-6 text-sm">
            <div className="flex items-center justify-between gap-3">
              <StatusBadge status={selected.status} />
              <span className="font-heading text-2xl font-bold text-ink-900 tabular-nums">
                {formatMoney(selected.amount_paise)}
              </span>
            </div>

            <dl className="divide-y divide-line rounded-xl border border-line bg-surface">
              <div className="flex items-start justify-between gap-4 px-4 py-3">
                <dt className="text-[13px] font-medium text-ink-700">
                  Booking ID
                </dt>
                <dd className="flex items-center gap-1.5 text-right font-mono text-xs text-ink-900 break-all">
                  <span>{selected.id}</span>
                  <button
                    type="button"
                    aria-label="Copy full booking ID"
                    onClick={() => void copyRef(selected.id)}
                    className="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-[6px] text-ink-500 hover:bg-ground hover:text-ink-900"
                  >
                    <Copy className="h-3.5 w-3.5" strokeWidth={1.75} />
                  </button>
                </dd>
              </div>

              <div className="flex items-center justify-between gap-4 px-4 py-3">
                <dt className="text-[13px] font-medium text-ink-700">
                  Parking space
                </dt>
                <dd className="text-right font-medium text-ink-900">
                  {selected.listing}
                </dd>
              </div>

              <div className="flex items-center justify-between gap-4 px-4 py-3">
                <dt className="text-[13px] font-medium text-ink-700">
                  Vehicle
                </dt>
                <dd className="flex items-center gap-2 text-right text-ink-900">
                  <span>{formatVehicleType(selected.vehicle)}</span>
                  <NumberPlate plate={selected.plate_number} />
                </dd>
              </div>

              <div className="flex items-center justify-between gap-4 px-4 py-3">
                <dt className="text-[13px] font-medium text-ink-700">Amount</dt>
                <dd className="text-right font-semibold text-ink-900 tabular-nums">
                  {formatMoney(selected.amount_paise)}
                </dd>
              </div>
            </dl>

            <p className="text-xs text-ink-500">
              Read-only record. Timeline and fee breakdown fields appear when
              returned by the API.
            </p>
          </div>
        )}
      </SideDrawer>
    </div>
  );
}
