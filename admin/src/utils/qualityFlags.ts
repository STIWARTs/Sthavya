import type { AdminListing } from "../types";

export type FlagSectionId =
  | "section-header"
  | "section-photos"
  | "section-document"
  | "section-map"
  | "section-bay";

export interface QualityFlag {
  id: string;
  label: string;
  sectionId: FlagSectionId;
  severity: "warning" | "danger";
}

// Reference city centres for distance validation (Raipur, Bhilai, Durg)
const CITY_CENTERS: Array<{ match: string; lat: number; lng: number }> = [
  { match: "raipur", lat: 21.2514, lng: 81.6296 },
  { match: "bhilai", lat: 21.1938, lng: 81.3509 },
  { match: "durg", lat: 21.1904, lng: 81.2849 },
];

export function haversineMeters(
  lat1: number,
  lon1: number,
  lat2: number,
  lon2: number,
): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const R = 6371000;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function median(values: number[]): number {
  const sorted = [...values].sort((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  return sorted.length % 2 === 0
    ? (sorted[mid - 1] + sorted[mid]) / 2
    : sorted[mid];
}

export function computeQualityFlags(
  listing: AdminListing,
  allListings: AdminListing[],
  failedPhotoIds: Record<string, boolean>,
): QualityFlag[] {
  const flags: QualityFlag[] = [];

  if (listing.documents.length === 0) {
    flags.push({
      id: "no-document",
      label: "No authority document attached",
      sectionId: "section-document",
      severity: "warning",
    });
  }

  if (listing.photos.length < 2) {
    flags.push({
      id: "few-photos",
      label:
        listing.photos.length === 0
          ? "No photos attached"
          : "Fewer than 2 photos",
      sectionId: "section-photos",
      severity: "warning",
    });
  }

  const hasBrokenPhoto = listing.photos.some((p) => failedPhotoIds[p.id]);
  if (hasBrokenPhoto) {
    flags.push({
      id: "broken-photo",
      label: "One or more photos failed to load",
      sectionId: "section-photos",
      severity: "danger",
    });
  }

  const address = (listing.address_private ?? "").trim();
  if (address.length > 0 && address.length < 10) {
    flags.push({
      id: "short-address",
      label: "Address shorter than 10 characters",
      sectionId: "section-header",
      severity: "warning",
    });
  }

  if (!(listing.description ?? "").trim()) {
    flags.push({
      id: "empty-description",
      label: "Description is empty",
      sectionId: "section-header",
      severity: "warning",
    });
  }

  if (listing.latitude == null || listing.longitude == null) {
    flags.push({
      id: "missing-pin",
      label: "Map pin missing",
      sectionId: "section-map",
      severity: "danger",
    });
  } else {
    const loc = (listing.locality ?? "").toLowerCase();
    const city = CITY_CENTERS.find((c) => loc.includes(c.match));
    if (city) {
      const distKm =
        haversineMeters(
          listing.latitude,
          listing.longitude,
          city.lat,
          city.lng,
        ) / 1000;
      if (distKm > 30) {
        flags.push({
          id: "far-pin",
          label: `Map pin is ${Math.round(distKm)} km from listed city`,
          sectionId: "section-map",
          severity: "danger",
        });
      }
    }
  }

  if (
    listing.length_m == null ||
    listing.width_m == null ||
    listing.length_m <= 0 ||
    listing.width_m <= 0
  ) {
    flags.push({
      id: "missing-bay-size",
      label: "Bay size missing",
      sectionId: "section-bay",
      severity: "warning",
    });
  }

  // Price outlier check when 3+ listings share the same locality
  if (listing.locality && listing.hourly_rate_paise != null) {
    const locKey = listing.locality.trim().toLowerCase();
    const peers = allListings.filter(
      (l) =>
        l.status !== "DRAFT" &&
        l.hourly_rate_paise != null &&
        (l.locality ?? "").trim().toLowerCase() === locKey,
    );
    if (peers.length >= 3) {
      const med = median(peers.map((p) => p.hourly_rate_paise as number));
      if (med > 0 && listing.hourly_rate_paise > med * 3) {
        flags.push({
          id: "price-high",
          label: "Price is more than 3× locality median",
          sectionId: "section-header",
          severity: "warning",
        });
      } else if (med > 0 && listing.hourly_rate_paise < med / 3) {
        flags.push({
          id: "price-low",
          label: "Price is under ⅓ of locality median",
          sectionId: "section-header",
          severity: "warning",
        });
      }
    }
  }

  // Duplicate check: same owner + title, or pin within 20 m
  const normTitle = (listing.title ?? "").trim().toLowerCase();
  const possibleDuplicate = allListings.find((other) => {
    if (other.id === listing.id || other.status === "DRAFT") return false;
    const sameOwnerAndTitle =
      normTitle.length > 0 &&
      other.owner_id === listing.owner_id &&
      (other.title ?? "").trim().toLowerCase() === normTitle;
    if (sameOwnerAndTitle) return true;
    if (
      listing.latitude != null &&
      listing.longitude != null &&
      other.latitude != null &&
      other.longitude != null
    ) {
      const distM = haversineMeters(
        listing.latitude,
        listing.longitude,
        other.latitude,
        other.longitude,
      );
      if (distM <= 20) return true;
    }
    return false;
  });

  if (possibleDuplicate) {
    flags.push({
      id: "possible-duplicate",
      label: `Possible duplicate of ${possibleDuplicate.title ?? "another listing"}`,
      sectionId: "section-map",
      severity: "warning",
    });
  }

  return flags;
}
