import { useMemo } from "react";
import { MapPin } from "lucide-react";
import type { AdminListing } from "../types";
import { GoogleListingsMap, groupListingsByPoint } from "./GoogleMapView";

export function SthavyaMapPinSvg({ className = "h-8 w-6" }: { className?: string }) {
  return (
    <svg
      xmlns="http://www.w3.org/2000/svg"
      viewBox="0 0 32 40"
      className={className}
      aria-hidden="true"
    >
      <path
        d="M16 1C7.7 1 1 7.6 1 15.8 1 27 16 39 16 39s15-12 15-23.200C31 7.600 24.300 1 16 1z"
        fill="var(--primary)"
        stroke="var(--card)"
        strokeWidth="2"
      />
      <path
        d="M11.500 24V8.500h6a5 5 0 010 10h-2.500V24zm3.500-9h2.300a1.500 1.500 0 000-3H15z"
        fill="var(--card)"
      />
    </svg>
  );
}

export function MapPinCard({
  latitude,
  longitude,
  locality,
  listing,
}: {
  latitude: number | null;
  longitude: number | null;
  locality: string | null;
  listing?: AdminListing;
}) {
  const hasCoords = latitude !== null && longitude !== null;

  const groups = useMemo(() => {
    if (!hasCoords) return [];
    const target: AdminListing = listing ?? {
      id: "preview",
      owner_id: "",
      owner_name: null,
      title: locality ?? "Listing",
      description: null,
      address_private: null,
      locality,
      latitude,
      longitude,
      access_instructions: null,
      parking_type: null,
      length_m: null,
      width_m: null,
      hourly_rate_paise: null,
      minimum_minutes: 60,
      time_zone: "Asia/Kolkata",
      authority_declared_at: null,
      status: "PENDING",
      is_active: false,
      review_note: null,
      is_demo: false,
      created_at: "",
      updated_at: "",
      vehicle_types: [],
      hours: [],
      photos: [],
      documents: [],
    };
    return groupListingsByPoint([target]).groups;
  }, [hasCoords, latitude, longitude, locality, listing]);

  return (
    <div className="flex flex-col gap-3 rounded-[12px] border border-border bg-card p-4">
      <div className="flex items-center justify-between gap-2">
        <div className="flex items-center gap-1.5 text-[13px] font-semibold text-foreground">
          <MapPin className="h-4 w-4 text-muted-foreground" strokeWidth={1.75} />
          Map pin
        </div>
        {hasCoords && (
          <span className="font-mono text-[12px] text-muted-foreground tabular-nums">
            {latitude.toFixed(4)}, {longitude.toFixed(4)}
          </span>
        )}
      </div>

      {hasCoords ? (
        <div className="relative h-[220px] w-full overflow-hidden rounded-[8px] border border-border bg-muted">
          <GoogleListingsMap
            groups={groups}
            selectedGroupKey={groups[0]?.key ?? null}
            fitTrigger={`${latitude},${longitude}`}
            heightClass="h-[220px]"
          />
        </div>
      ) : (
        <div className="flex h-[220px] items-center justify-center rounded-[8px] border border-border bg-muted text-sm text-muted-foreground">
          Coordinates not provided.
        </div>
      )}

      <div className="flex items-center justify-between gap-2 text-[12px] text-muted-foreground">
        <span className="truncate">{locality ?? "Locality not set"}</span>
        {hasCoords && (
          <a
            href={`https://www.google.com/maps?q=${latitude},${longitude}`}
            target="_blank"
            rel="noreferrer"
            className="shrink-0 font-medium text-primary hover:underline"
          >
            Open in Google Maps
          </a>
        )}
      </div>
    </div>
  );
}
