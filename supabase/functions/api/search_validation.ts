import { ApiError } from "./listing_draft_validation.ts";

const allowedVehicles = new Set(["TWO_WHEELER", "HATCHBACK", "SEDAN", "SUV"]);
const allowedRadii = new Set([1000, 3000, 5000]);
const allowedParkingTypes = new Set(["OPEN", "COVERED"]);
const allowedSorts = new Set(["NEAREST", "LOWEST_PRICE"]);

export type SearchQuery = {
  lat: number;
  lng: number;
  start_at: string;
  end_at: string;
  vehicle_type: string;
  radius_m: number;
  min_hourly_rate_paise: number | null;
  max_hourly_rate_paise: number | null;
  parking_type: string | null;
  sort: "NEAREST" | "LOWEST_PRICE";
};

export function parseSearchQuery(params: URLSearchParams): SearchQuery {
  const lat = parseNumber(params.get("lat"), "lat", -90, 90);
  const lng = parseNumber(params.get("lng"), "lng", -180, 180);
  const startAt = parseTimestamp(params.get("start_at"), "start_at");
  const endAt = parseTimestamp(params.get("end_at"), "end_at");
  if (Date.parse(startAt) >= Date.parse(endAt)) {
    throw new ApiError(
      400,
      "INVALID_TIME_WINDOW",
      "end_at must be after start_at.",
    );
  }

  const vehicleType = (params.get("vehicle_type") ?? "").trim().toUpperCase();
  if (!allowedVehicles.has(vehicleType)) {
    throw new ApiError(
      400,
      "INVALID_VEHICLE_TYPE",
      "vehicle_type must be TWO_WHEELER, HATCHBACK, SEDAN, or SUV.",
    );
  }

  const radiusRaw = params.get("radius_m");
  const radius = radiusRaw === null ? 3000 : Number(radiusRaw);
  if (!Number.isInteger(radius) || !allowedRadii.has(radius)) {
    throw new ApiError(
      400,
      "INVALID_RADIUS",
      "radius_m must be 1000, 3000, or 5000.",
    );
  }

  const minRate = parseOptionalInteger(
    params.get("min_hourly_rate_paise"),
    "min_hourly_rate_paise",
  );
  const maxRate = parseOptionalInteger(
    params.get("max_hourly_rate_paise"),
    "max_hourly_rate_paise",
  );
  if (minRate !== null && maxRate !== null && minRate > maxRate) {
    throw new ApiError(
      400,
      "INVALID_PRICE_RANGE",
      "min_hourly_rate_paise cannot exceed max_hourly_rate_paise.",
    );
  }

  const parkingRaw = params.get("parking_type");
  const parkingType =
    parkingRaw === null || parkingRaw.trim() === ""
      ? null
      : parkingRaw.trim().toUpperCase();
  if (parkingType !== null && !allowedParkingTypes.has(parkingType)) {
    throw new ApiError(
      400,
      "INVALID_PARKING_TYPE",
      "parking_type must be OPEN or COVERED.",
    );
  }

  const sortRaw = params.get("sort");
  const sort =
    sortRaw === null || sortRaw.trim() === ""
      ? "NEAREST"
      : sortRaw.trim().toUpperCase();
  if (!allowedSorts.has(sort)) {
    throw new ApiError(
      400,
      "INVALID_SORT",
      "sort must be NEAREST or LOWEST_PRICE.",
    );
  }

  return {
    lat,
    lng,
    start_at: startAt,
    end_at: endAt,
    vehicle_type: vehicleType,
    radius_m: radius,
    min_hourly_rate_paise: minRate,
    max_hourly_rate_paise: maxRate,
    parking_type: parkingType,
    sort: sort as "NEAREST" | "LOWEST_PRICE",
  };
}

function parseNumber(
  raw: string | null,
  name: string,
  min: number,
  max: number,
): number {
  if (raw === null || raw.trim() === "") {
    throw new ApiError(400, "MISSING_PARAMETER", `${name} is required.`);
  }
  const value = Number(raw);
  if (!Number.isFinite(value) || value < min || value > max) {
    throw new ApiError(
      400,
      "INVALID_COORDINATES",
      `${name} must be between ${min} and ${max}.`,
    );
  }
  return value;
}

function parseTimestamp(raw: string | null, name: string): string {
  if (raw === null || raw.trim() === "") {
    throw new ApiError(400, "MISSING_PARAMETER", `${name} is required.`);
  }
  const trimmed = raw.trim();
  if (
    !/(?:Z|[+-]\d{2}:\d{2})$/.test(trimmed) ||
    Number.isNaN(Date.parse(trimmed))
  ) {
    throw new ApiError(
      400,
      "INVALID_TIMESTAMP",
      `${name} must be an ISO 8601 timestamp with an explicit offset.`,
    );
  }
  return trimmed;
}

function parseOptionalInteger(
  raw: string | null,
  name: string,
): number | null {
  if (raw === null || raw.trim() === "") {
    return null;
  }
  if (!/^\d+$/.test(raw.trim())) {
    throw new ApiError(
      400,
      "INVALID_PRICE_RANGE",
      `${name} must be a non-negative integer.`,
    );
  }
  return Number(raw.trim());
}
