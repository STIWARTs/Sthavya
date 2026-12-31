import { useEffect, useState } from "react";
import {
  AdvancedMarker,
  APIProvider,
  Map as GoogleMap,
  useMap,
} from "@vis.gl/react-google-maps";
import {
  CircleCheck,
  CirclePause,
  CircleX,
  Clock,
  PencilLine,
} from "lucide-react";
import type { AdminListing, ListingStatus } from "../types";

export const RAIPUR_CENTER = { lat: 21.2514, lng: 81.6296 };

export const GOOGLE_MAPS_KEY = (
  import.meta.env.VITE_GOOGLE_MAPS_API_KEY as string | undefined
)?.trim();

export const GOOGLE_MAPS_MAP_ID =
  (import.meta.env.VITE_GOOGLE_MAPS_MAP_ID as string | undefined)?.trim() ||
  "DEMO_MAP_ID";

export const MISSING_KEY_MESSAGE =
  "Add VITE_GOOGLE_MAPS_API_KEY to admin/.env.local and restart.";
export const AUTH_FAILURE_MESSAGE =
  "Google rejected the map key. Check the API and website restrictions in Google Cloud.";

export interface PinGroup {
  key: string;
  lat: number;
  lng: number;
  listings: AdminListing[];
  primaryStatus: ListingStatus;
}

const STATUS_PRIORITY: Record<ListingStatus, number> = {
  PENDING: 0,
  APPROVED: 1,
  REJECTED: 2,
  SUSPENDED: 3,
  DRAFT: 4,
};

export function groupListingsByPoint(listings: AdminListing[]): {
  groups: PinGroup[];
  missingCount: number;
} {
  const byPoint = new Map<string, AdminListing[]>();
  let missingCount = 0;

  for (const listing of listings) {
    if (
      listing.latitude == null ||
      listing.longitude == null ||
      Number.isNaN(listing.latitude) ||
      Number.isNaN(listing.longitude)
    ) {
      missingCount += 1;
      continue;
    }
    const key = `${listing.latitude.toFixed(5)},${listing.longitude.toFixed(5)}`;
    const bucket = byPoint.get(key) ?? [];
    bucket.push(listing);
    byPoint.set(key, bucket);
  }

  const groups: PinGroup[] = [];
  for (const [key, items] of byPoint.entries()) {
    const sorted = [...items].sort(
      (a, b) => STATUS_PRIORITY[a.status] - STATUS_PRIORITY[b.status],
    );
    groups.push({
      key,
      lat: sorted[0].latitude as number,
      lng: sorted[0].longitude as number,
      listings: sorted,
      primaryStatus: sorted[0].status,
    });
  }

  return { groups, missingCount };
}

export function useIsDarkMode(): boolean {
  const [isDark, setIsDark] = useState(() =>
    typeof document !== "undefined"
      ? document.documentElement.classList.contains("dark")
      : false,
  );

  useEffect(() => {
    if (typeof document === "undefined" || typeof MutationObserver === "undefined") {
      return;
    }
    const observer = new MutationObserver(() => {
      setIsDark(document.documentElement.classList.contains("dark"));
    });
    observer.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ["class"],
    });
    return () => observer.disconnect();
  }, []);

  return isDark;
}

export function useGoogleMapsAuthFailure(): boolean {
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    if (typeof window === "undefined") return;
    const win = window as unknown as { gm_authFailure?: () => void };
    const previous = win.gm_authFailure;
    win.gm_authFailure = () => {
      setFailed(true);
      if (typeof previous === "function") previous();
    };
    return () => {
      win.gm_authFailure = previous;
    };
  }, []);

  return failed;
}

const PIN_STYLES: Record<ListingStatus, string> = {
  PENDING: "bg-warning-bg text-warning border-warning/40",
  APPROVED: "bg-success-bg text-success border-success/40",
  REJECTED: "bg-danger-bg text-danger border-danger/40",
  SUSPENDED: "bg-neutral-bg text-neutral border-neutral/40",
  DRAFT: "bg-neutral-bg text-neutral border-neutral/40",
};

function PinStatusIcon({ status }: { status: ListingStatus }) {
  const cls = "h-3 w-3 shrink-0";
  if (status === "PENDING") return <Clock className={cls} strokeWidth={2} />;
  if (status === "APPROVED") return <CircleCheck className={cls} strokeWidth={2} />;
  if (status === "REJECTED") return <CircleX className={cls} strokeWidth={2} />;
  if (status === "SUSPENDED") return <CirclePause className={cls} strokeWidth={2} />;
  return <PencilLine className={cls} strokeWidth={2} />;
}

function formatShortRupee(paise: number | null): string {
  if (paise == null || Number.isNaN(paise)) return "—";
  const rupees = Math.round(paise / 100);
  return `₹${new Intl.NumberFormat("en-IN").format(rupees)}`;
}

function MapController({
  groups,
  panTarget,
  fitTrigger,
}: {
  groups: PinGroup[];
  panTarget: { lat: number; lng: number } | null;
  fitTrigger: string;
}) {
  const map = useMap();

  useEffect(() => {
    if (!map || groups.length === 0) return;
    if (groups.length === 1) {
      map.panTo({ lat: groups[0].lat, lng: groups[0].lng });
      map.setZoom(16);
      return;
    }
    const g = (
      window as unknown as {
        google?: {
          maps?: {
            LatLngBounds?: new () => {
              extend(point: { lat: number; lng: number }): void;
            };
          };
        };
      }
    ).google;
    if (!g?.maps?.LatLngBounds) return;
    const bounds = new g.maps.LatLngBounds();
    for (const group of groups) {
      bounds.extend({ lat: group.lat, lng: group.lng });
    }
    map.fitBounds(bounds as Parameters<typeof map.fitBounds>[0], 56);
  }, [map, fitTrigger]);

  useEffect(() => {
    if (!map || !panTarget) return;
    map.panTo(panTarget);
    const currentZoom = map.getZoom();
    if (currentZoom != null && currentZoom < 15) {
      map.setZoom(15);
    }
  }, [map, panTarget]);

  return null;
}

export function GoogleListingsMap({
  groups,
  selectedGroupKey,
  onSelectGroup,
  panTarget,
  fitTrigger,
  heightClass = "h-full",
}: {
  groups: PinGroup[];
  selectedGroupKey: string | null;
  onSelectGroup?: (group: PinGroup) => void;
  panTarget?: { lat: number; lng: number } | null;
  fitTrigger: string;
  heightClass?: string;
}) {
  const isDark = useIsDarkMode();
  const authFailed = useGoogleMapsAuthFailure();
  const [scriptFailed, setScriptFailed] = useState(false);

  if (!GOOGLE_MAPS_KEY) {
    return (
      <div
        role="status"
        className={`flex ${heightClass} min-h-[200px] w-full items-center justify-center bg-muted p-6 text-center text-sm text-muted-foreground`}
      >
        <p className="max-w-sm font-medium text-foreground">
          {MISSING_KEY_MESSAGE}
        </p>
      </div>
    );
  }

  if (authFailed || scriptFailed) {
    return (
      <div
        role="alert"
        className={`flex ${heightClass} min-h-[200px] w-full items-center justify-center bg-danger-bg p-6 text-center text-sm text-danger`}
      >
        <p className="max-w-sm font-medium">{AUTH_FAILURE_MESSAGE}</p>
      </div>
    );
  }

  return (
    <div className={`${heightClass} min-h-[200px] w-full`}>
      <APIProvider
        apiKey={GOOGLE_MAPS_KEY}
        onError={() => setScriptFailed(true)}
      >
        <GoogleMap
          key={isDark ? "dark" : "light"}
          mapId={GOOGLE_MAPS_MAP_ID}
          defaultCenter={
            groups[0]
              ? { lat: groups[0].lat, lng: groups[0].lng }
              : RAIPUR_CENTER
          }
          defaultZoom={groups.length === 1 ? 16 : 12}
          colorScheme={isDark ? "DARK" : "LIGHT"}
          gestureHandling="greedy"
          style={{ width: "100%", height: "100%" }}
        >
          <MapController
            groups={groups}
            panTarget={panTarget ?? null}
            fitTrigger={fitTrigger}
          />
          {groups.map((group) => {
            const isSelected = group.key === selectedGroupKey;
            const isCluster = group.listings.length > 1;
            const label = isCluster
              ? `${group.listings.length}`
              : formatShortRupee(group.listings[0].hourly_rate_paise);

            return (
              <AdvancedMarker
                key={group.key}
                position={{ lat: group.lat, lng: group.lng }}
                title={
                  isCluster
                    ? `${group.listings.length} listings at this pin`
                    : (group.listings[0].title ?? "Listing")
                }
                zIndex={isSelected ? 20 : 1}
                onClick={() => onSelectGroup?.(group)}
              >
                <span
                  className={`inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-[12px] font-semibold whitespace-nowrap shadow-sm transition-transform tabular-nums ${
                    PIN_STYLES[group.primaryStatus]
                  } ${
                    isSelected
                      ? "scale-110 ring-2 ring-primary ring-offset-1"
                      : "hover:scale-105"
                  }`}
                >
                  <PinStatusIcon status={group.primaryStatus} />
                  <span>{label}</span>
                </span>
              </AdvancedMarker>
            );
          })}
        </GoogleMap>
      </APIProvider>
    </div>
  );
}
