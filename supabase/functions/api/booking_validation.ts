import { ApiError } from "./listing_draft_validation.ts";

const allowedVehicles = new Set(["TWO_WHEELER", "HATCHBACK", "SEDAN", "SUV"]);
const allowedBookingStatuses = new Set([
  "CONFIRMED",
  "CHECKED_IN",
  "COMPLETED",
  "CANCELLED",
  "NO_SHOW",
]);

export type CreateBookingInput = {
  request_id: string;
  listing_id: string;
  start_at: string;
  end_at: string;
  vehicle_type: string;
  expected_amount_paise: number;
};

export function parseBookingStatusFilter(value: string | null): string | null {
  if (value === null || value.trim() === "") return null;
  const normalized = value.trim().toUpperCase();
  if (!allowedBookingStatuses.has(normalized)) {
    throw new ApiError(
      400,
      "INVALID_STATUS_FILTER",
      "Status filter must be CONFIRMED, CHECKED_IN, COMPLETED, CANCELLED, or NO_SHOW.",
    );
  }
  return normalized;
}

export function parseCreateBookingInput(body: unknown): CreateBookingInput {
  const record = assertObject(body, "INVALID_BOOKING_REQUEST");
  const requestId = requireUuidField(record.request_id, "request_id");
  const listingId = requireUuidField(record.listing_id, "listing_id");
  const startAt = requireTimestamp(record.start_at, "start_at");
  const endAt = requireTimestamp(record.end_at, "end_at");
  if (Date.parse(startAt) >= Date.parse(endAt)) {
    throw new ApiError(
      400,
      "INVALID_BOOKING_REQUEST",
      "end_at must be after start_at.",
    );
  }
  const vehicleType = typeof record.vehicle_type === "string"
    ? record.vehicle_type.trim().toUpperCase()
    : "";
  if (!allowedVehicles.has(vehicleType)) {
    throw new ApiError(
      422,
      "VEHICLE_NOT_SUPPORTED",
      "vehicle_type must be TWO_WHEELER, HATCHBACK, SEDAN, or SUV.",
    );
  }
  const expected = record.expected_amount_paise;
  if (typeof expected !== "number" || !Number.isInteger(expected) || expected <= 0) {
    throw new ApiError(
      400,
      "INVALID_BOOKING_REQUEST",
      "expected_amount_paise must be a positive integer.",
    );
  }
  return {
    request_id: requestId,
    listing_id: listingId,
    start_at: startAt,
    end_at: endAt,
    vehicle_type: vehicleType,
    expected_amount_paise: expected,
  };
}

export function parseCancelBookingInput(body: unknown): { reason: string } {
  const record = assertObject(body, "INVALID_CANCELLATION_REQUEST");
  if (typeof record.reason !== "string" || record.reason.trim() === "") {
    throw new ApiError(
      422,
      "INVALID_CANCELLATION_REQUEST",
      "Provide a cancellation reason.",
    );
  }
  return { reason: record.reason.trim() };
}

export function parseCheckInInput(body: unknown): { booking_code: string } {
  const record = assertObject(body, "BOOKING_CODE_MISMATCH");
  return {
    booking_code: requireUuidField(record.booking_code, "booking_code"),
  };
}

function requireUuidField(value: unknown, name: string): string {
  if (
    typeof value !== "string" ||
    !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i
      .test(value)
  ) {
    throw new ApiError(400, "INVALID_BOOKING_REQUEST", `${name} must be a UUID.`);
  }
  return value;
}

function requireTimestamp(value: unknown, name: string): string {
  if (
    typeof value !== "string" ||
    !/(?:Z|[+-]\d{2}:\d{2})$/.test(value.trim()) ||
    Number.isNaN(Date.parse(value.trim()))
  ) {
    throw new ApiError(
      400,
      "INVALID_BOOKING_REQUEST",
      `${name} must be an ISO 8601 timestamp with an explicit offset.`,
    );
  }
  return value.trim();
}

function assertObject(body: unknown, code: string): Record<string, unknown> {
  if (typeof body !== "object" || body === null || Array.isArray(body)) {
    throw new ApiError(400, code, "The request body must be a JSON object.");
  }
  return body as Record<string, unknown>;
}
