import { useMemo, useState } from "react";
import { Info, MapPin } from "lucide-react";
import type { AdminListing, ListingStatus } from "../types";
import { formatMoney } from "../utils/format";
import { EmptyState } from "./EmptyState";
import { StatusBadge } from "./StatusBadge";

const MAPS_KEY = (
  import.meta.env.VITE_GOOGLE_MAPS_API_KEY as string | undefined
)?.trim();

export function MapPage({
  listings,
  onReviewListing,
}: {
  listings: AdminListing[];
  onReviewListing: (filter: ListingStatus | "ALL", listingId: string) => void;
}) {
  const [localityFilter, setLocalityFilter] = useState("ALL");

  const submitted = useMemo(
    () => listings.filter((l) => l.status !== "DRAFT"),
    [listings],
  );

  const localities = useMemo(() => {
    const set = new Set<string>();
    for (const l of submitted) {
      set.add((l.locality ?? "Unspecified").trim() || "Unspecified");
    }
    return Array.from(set).sort((a, b) => a.localeCompare(b));
  }, [submitted]);

  const filtered = useMemo(() => {
    if (localityFilter === "ALL") return submitted;
    return submitted.filter(
      (l) =>
        ((l.locality ?? "Unspecified").trim() || "Unspecified") ===
        localityFilter,
    );
  }, [submitted, localityFilter]);

  const grouped = useMemo(() => {
    const map = new Map<string, AdminListing[]>();
    for (const l of filtered) {
      const key = (l.locality ?? "Unspecified").trim() || "Unspecified";
      const list = map.get(key) ?? [];
      list.push(l);
      map.set(key, list);
    }
    return Array.from(map.entries()).sort(([a], [b]) => a.localeCompare(b));
  }, [filtered]);

  return (
    <div className="flex w-full flex-col gap-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <label className="flex items-center gap-2 text-[13px] text-muted-foreground">
          <span>Locality</span>
          <select
            aria-label="Filter map by locality"
            value={localityFilter}
            onChange={(e) => setLocalityFilter(e.target.value)}
            className="h-9 rounded-[8px] border border-input bg-card px-2.5 text-[13px] font-medium text-foreground focus:border-ring focus:outline-none"
          >
            <option value="ALL">All localities ({submitted.length})</option>
            {localities.map((loc) => (
              <option key={loc} value={loc}>
                {loc}
              </option>
            ))}
          </select>
        </label>
        <span className="text-[12px] text-muted-foreground tabular-nums">
          {filtered.length} {filtered.length === 1 ? "listing" : "listings"}
        </span>
      </div>

      {!MAPS_KEY && (
        <div className="flex items-start gap-2.5 rounded-[10px] border border-border bg-primary-soft/60 px-4 py-3 text-[13px] text-foreground">
          <Info className="mt-0.5 h-4 w-4 shrink-0 text-primary" strokeWidth={1.75} />
          <p>
            Google Maps is not configured in this environment. Set{" "}
            <code className="rounded bg-card px-1.5 py-0.5 font-mono text-[12px]">
              VITE_GOOGLE_MAPS_API_KEY
            </code>{" "}
            in <code className="font-mono text-[12px]">admin/.env.local</code> to
            enable the interactive map. Listings are grouped by locality below.
          </p>
        </div>
      )}

      {grouped.length === 0 ? (
        <EmptyState
          variant="queue"
          title="No listings found for this locality."
        />
      ) : (
        <div className="space-y-4">
          {grouped.map(([locality, items]) => (
            <section
              key={locality}
              className="overflow-hidden rounded-[12px] border border-border bg-card"
            >
              <div className="flex items-center justify-between border-b border-border px-4 py-2.5">
                <div className="flex items-center gap-2">
                  <MapPin className="h-4 w-4 text-primary" strokeWidth={1.75} />
                  <h2 className="text-[15px] font-semibold text-foreground">
                    {locality}
                  </h2>
                </div>
                <span className="text-[12px] text-muted-foreground tabular-nums">
                  {items.length}
                </span>
              </div>
              <div className="divide-y divide-border">
                {items.map((item) => (
                  <div
                    key={item.id}
                    className="flex flex-wrap items-center justify-between gap-3 px-4 py-3"
                  >
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-[14px] font-semibold text-foreground">
                        {item.title ?? "Untitled listing"}
                      </p>
                      <p className="text-[12px] text-muted-foreground tabular-nums">
                        {item.latitude != null && item.longitude != null
                          ? `${item.latitude.toFixed(4)}, ${item.longitude.toFixed(4)}`
                          : "Coordinates missing"}
                        {" · "}
                        {item.hourly_rate_paise != null
                          ? `${formatMoney(item.hourly_rate_paise)}/hr`
                          : "Rate unset"}
                      </p>
                    </div>
                    <div className="flex items-center gap-2.5">
                      <StatusBadge status={item.status} />
                      <button
                        type="button"
                        onClick={() => onReviewListing("ALL", item.id)}
                        className="inline-flex h-9 items-center rounded-[8px] border border-border bg-card px-3 text-[13px] font-medium text-foreground transition-colors hover:bg-accent"
                      >
                        Review
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            </section>
          ))}
        </div>
      )}
    </div>
  );
}
