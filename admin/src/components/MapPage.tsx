import { useEffect, useMemo, useRef, useState } from "react";
import { MapPin, X } from "lucide-react";
import type { AdminListing, ListingStatus } from "../types";
import { formatMoney } from "../utils/format";
import {
  GoogleListingsMap,
  groupListingsByPoint,
  type PinGroup,
} from "./GoogleMapView";
import { PageHeader } from "./shell/PageHeader";
import { StatusBadge } from "./StatusBadge";

const STATUS_OPTIONS: Array<{ value: ListingStatus | "ALL"; label: string }> = [
  { value: "ALL", label: "All statuses" },
  { value: "PENDING", label: "Pending" },
  { value: "APPROVED", label: "Approved" },
  { value: "REJECTED", label: "Rejected" },
  { value: "SUSPENDED", label: "Suspended" },
];

export function MapPage({
  listings,
  onReviewListing,
}: {
  listings: AdminListing[];
  onReviewListing: (filter: ListingStatus | "ALL", listingId: string) => void;
}) {
  const [localityFilter, setLocalityFilter] = useState("ALL");
  const [statusFilter, setStatusFilter] = useState<ListingStatus | "ALL">("ALL");
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [selectedGroupKey, setSelectedGroupKey] = useState<string | null>(null);
  const [panTarget, setPanTarget] = useState<{ lat: number; lng: number } | null>(
    null,
  );
  const rowRefs = useRef<Map<string, HTMLButtonElement>>(new Map());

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
    return submitted.filter((l) => {
      if (statusFilter !== "ALL" && l.status !== statusFilter) return false;
      if (localityFilter !== "ALL") {
        const loc = (l.locality ?? "Unspecified").trim() || "Unspecified";
        if (loc !== localityFilter) return false;
      }
      return true;
    });
  }, [submitted, localityFilter, statusFilter]);

  const { groups, missingCount } = useMemo(
    () => groupListingsByPoint(filtered),
    [filtered],
  );

  const fitTrigger = useMemo(
    () =>
      `${localityFilter}|${statusFilter}|${groups.map((g) => g.key).join(",")}`,
    [localityFilter, statusFilter, groups],
  );

  const selectedGroup = useMemo(
    () => groups.find((g) => g.key === selectedGroupKey) ?? null,
    [groups, selectedGroupKey],
  );

  // Scroll selected row into view when pin is clicked
  useEffect(() => {
    if (!selectedId) return;
    const el = rowRefs.current.get(selectedId);
    if (el && typeof el.scrollIntoView === "function") {
      el.scrollIntoView({ behavior: "smooth", block: "nearest" });
    }
  }, [selectedId]);

  function handleSelectGroup(group: PinGroup) {
    setSelectedGroupKey(group.key);
    setSelectedId(group.listings[0]?.id ?? null);
    setPanTarget({ lat: group.lat, lng: group.lng });
  }

  function handleSelectRow(listing: AdminListing) {
    setSelectedId(listing.id);
    if (listing.latitude != null && listing.longitude != null) {
      const key = `${listing.latitude.toFixed(5)},${listing.longitude.toFixed(5)}`;
      setSelectedGroupKey(key);
      setPanTarget({ lat: listing.latitude, lng: listing.longitude });
    } else {
      setSelectedGroupKey(null);
    }
  }

  return (
    <div className="flex w-full flex-col-reverse min-[900px]:h-[calc(100dvh-var(--shell-top,0px))] min-[900px]:flex-row min-[900px]:overflow-hidden">
      {/* Left Panel (360px): title, filters, scrollable listing list */}
      <section
        aria-label="Map listings"
        className="flex min-h-0 w-full flex-col border-t border-border bg-card min-[900px]:w-[360px] min-[900px]:shrink-0 min-[900px]:border-t-0 min-[900px]:border-r"
      >
        <div className="shrink-0 space-y-2.5 border-b border-border p-3">
          <PageHeader title="Map" />
          <div className="grid grid-cols-2 gap-2">
            <select
              aria-label="Filter map by locality"
              value={localityFilter}
              onChange={(e) => {
                setLocalityFilter(e.target.value);
                setSelectedGroupKey(null);
              }}
              className="h-9 w-full rounded-[8px] border border-input bg-background px-2.5 text-[13px] font-medium text-foreground focus:border-ring focus:outline-none"
            >
              <option value="ALL">All localities</option>
              {localities.map((loc) => (
                <option key={loc} value={loc}>
                  {loc}
                </option>
              ))}
            </select>

            <select
              aria-label="Filter map by status"
              value={statusFilter}
              onChange={(e) => {
                setStatusFilter(e.target.value as ListingStatus | "ALL");
                setSelectedGroupKey(null);
              }}
              className="h-9 w-full rounded-[8px] border border-input bg-background px-2.5 text-[13px] font-medium text-foreground focus:border-ring focus:outline-none"
            >
              {STATUS_OPTIONS.map((opt) => (
                <option key={opt.value} value={opt.value}>
                  {opt.label}
                </option>
              ))}
            </select>
          </div>

          <div className="flex items-center justify-between gap-2 text-[12px] text-muted-foreground tabular-nums">
            <span>
              {filtered.length} {filtered.length === 1 ? "listing" : "listings"}
            </span>
            {missingCount > 0 && (
              <span className="font-medium text-warning">
                {missingCount}{" "}
                {missingCount === 1
                  ? "listing has no map pin"
                  : "listings have no map pin"}
              </span>
            )}
          </div>
        </div>

        <div className="min-h-0 flex-1 divide-y divide-border overflow-y-auto">
          {filtered.length === 0 ? (
            <p className="p-6 text-center text-[13px] text-muted-foreground">
              No listings match these filters.
            </p>
          ) : (
            filtered.map((item) => {
              const isSelected = item.id === selectedId;
              const hasPin = item.latitude != null && item.longitude != null;
              return (
                <button
                  key={item.id}
                  ref={(node) => {
                    if (node) rowRefs.current.set(item.id, node);
                    else rowRefs.current.delete(item.id);
                  }}
                  type="button"
                  aria-current={isSelected ? "true" : undefined}
                  onClick={() => handleSelectRow(item)}
                  className={`flex w-full items-start justify-between gap-3 px-3.5 py-3 text-left transition-colors ${
                    isSelected
                      ? "bg-primary-soft/70"
                      : "hover:bg-accent"
                  }`}
                >
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-[14px] font-semibold text-foreground">
                      {item.title ?? "Untitled listing"}
                    </p>
                    <p className="mt-0.5 flex items-center gap-1 truncate text-[12px] text-muted-foreground">
                      <MapPin className="h-3 w-3 shrink-0" strokeWidth={1.75} />
                      <span className="truncate">
                        {item.locality ?? "Locality not set"}
                      </span>
                      {!hasPin && (
                        <span className="shrink-0 font-medium text-warning">
                          · No pin
                        </span>
                      )}
                    </p>
                    <div className="mt-1.5">
                      <StatusBadge status={item.status} />
                    </div>
                  </div>
                  <div className="shrink-0 text-right">
                    <span className="text-[13px] font-semibold text-foreground tabular-nums">
                      {item.hourly_rate_paise != null
                        ? `${formatMoney(item.hourly_rate_paise)}/hr`
                        : "—"}
                    </span>
                  </div>
                </button>
              );
            })
          )}
        </div>
      </section>

      {/* Right Panel: Full-height Google Map + floating selected pin card */}
      <div className="relative h-[50vh] min-w-0 flex-1 min-[900px]:h-full">
        <GoogleListingsMap
          groups={groups}
          selectedGroupKey={selectedGroupKey}
          onSelectGroup={handleSelectGroup}
          panTarget={panTarget}
          fitTrigger={fitTrigger}
          heightClass="h-full"
        />

        {selectedGroup && (
          <div className="shadow-float absolute right-4 bottom-4 left-4 z-10 max-h-[45%] max-w-sm overflow-y-auto rounded-[12px] border border-border bg-popover p-3.5 text-popover-foreground sm:left-auto sm:w-80">
            <div className="mb-2 flex items-center justify-between gap-2">
              <span className="text-[12px] font-semibold text-muted-foreground">
                {selectedGroup.listings.length === 1
                  ? "Selected bay"
                  : `${selectedGroup.listings.length} listings at this pin`}
              </span>
              <button
                type="button"
                aria-label="Close pin card"
                onClick={() => setSelectedGroupKey(null)}
                className="inline-flex h-7 w-7 items-center justify-center rounded-[6px] text-muted-foreground hover:bg-accent hover:text-foreground"
              >
                <X className="h-4 w-4" strokeWidth={1.75} />
              </button>
            </div>

            <div className="divide-y divide-border">
              {selectedGroup.listings.map((item) => (
                <div key={item.id} className="py-2.5 first:pt-0 last:pb-0">
                  <div className="flex items-start justify-between gap-2">
                    <div className="min-w-0">
                      <p className="truncate text-[14px] font-semibold text-foreground">
                        {item.title ?? "Untitled listing"}
                      </p>
                      <p className="truncate text-[12px] text-muted-foreground">
                        {item.locality ?? "Locality not set"}
                      </p>
                    </div>
                    <span className="shrink-0 text-[13px] font-semibold text-foreground tabular-nums">
                      {item.hourly_rate_paise != null
                        ? `${formatMoney(item.hourly_rate_paise)}/hr`
                        : "—"}
                    </span>
                  </div>
                  <div className="mt-2 flex items-center justify-between gap-2">
                    <StatusBadge status={item.status} />
                    <button
                      type="button"
                      onClick={() => onReviewListing("ALL", item.id)}
                      className="inline-flex h-8 items-center rounded-[8px] bg-primary px-3 text-[12px] font-medium text-primary-foreground transition-colors hover:bg-primary-hover"
                    >
                      Review
                    </button>
                  </div>
                </div>
              ))}
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
