export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
  ) {
    super(message);
  }
}

export type ListingHourInput = {
  weekday: number;
  opens_at: string;
  closes_at: string;
};

export type ListingDraftInput = Record<string, unknown> & {
  title?: string | null;
  description?: string | null;
  address_private?: string | null;
  locality?: string | null;
  latitude?: number | null;
  longitude?: number | null;
  access_instructions?: string | null;
  parking_type?: "OPEN" | "COVERED" | null;
  length_m?: number | null;
  width_m?: number | null;
  vehicle_types?: string[];
  hourly_rate_paise?: number | null;
  minimum_minutes?: number;
  time_zone?: "Asia/Kolkata";
  hours?: ListingHourInput[];
};

const listingFields = new Set([
  "title",
  "description",
  "address_private",
  "locality",
  "latitude",
  "longitude",
  "access_instructions",
  "parking_type",
  "length_m",
  "width_m",
  "vehicle_types",
  "hourly_rate_paise",
  "minimum_minutes",
  "time_zone",
  "hours",
]);

const vehicleTypes = new Set(["TWO_WHEELER", "HATCHBACK", "SEDAN", "SUV"]);
const timePattern = /^(?:[01]\d|2[0-3]):[0-5]\d$/;

export function parseListingDraftInput(value: unknown): ListingDraftInput {
  if (!isRecord(value)) {
    throw new ApiError(
      400,
      "INVALID_LISTING_FIELDS",
      "Expected a JSON object.",
    );
  }

  for (const key of Object.keys(value)) {
    if (!listingFields.has(key)) {
      throw new ApiError(
        400,
        "INVALID_LISTING_FIELDS",
        `Unknown listing field: ${key}.`,
      );
    }
  }

  const result: ListingDraftInput = {};

  for (
    const field of [
      "title",
      "description",
      "address_private",
      "locality",
      "access_instructions",
    ] as const
  ) {
    if (field in value) {
      const fieldValue = value[field];
      if (fieldValue !== null && typeof fieldValue !== "string") {
        throw new ApiError(
          400,
          "INVALID_LISTING_FIELDS",
          `${field} must be text or null.`,
        );
      }
      result[field] = typeof fieldValue === "string"
        ? fieldValue.trim() || null
        : null;
    }
  }

  if ("parking_type" in value) {
    const parkingType = value.parking_type;
    if (
      parkingType !== null && parkingType !== "OPEN" &&
      parkingType !== "COVERED"
    ) {
      throw new ApiError(
        400,
        "INVALID_LISTING_FIELDS",
        "parking_type is invalid.",
      );
    }
    result.parking_type = parkingType;
  }

  for (const field of ["length_m", "width_m"] as const) {
    if (field in value) {
      result[field] = parsePositiveDecimal(value[field], field);
    }
  }

  if ("hourly_rate_paise" in value) {
    const rate = value.hourly_rate_paise;
    if (rate === null) {
      result.hourly_rate_paise = null;
    } else if (
      typeof rate !== "number" || !Number.isSafeInteger(rate) || rate <= 0
    ) {
      throw new ApiError(
        422,
        "INVALID_HOURLY_RATE",
        "The hourly rate must be a positive whole number of paise.",
      );
    } else {
      result.hourly_rate_paise = rate;
    }
  }

  if ("minimum_minutes" in value) {
    const minimumMinutes = value.minimum_minutes;
    if (
      typeof minimumMinutes !== "number" ||
      !Number.isInteger(minimumMinutes) ||
      minimumMinutes < 60
    ) {
      throw new ApiError(
        422,
        "INVALID_MINIMUM_DURATION",
        "The minimum duration must be at least 60 minutes.",
      );
    }
    result.minimum_minutes = minimumMinutes;
  }

  if ("time_zone" in value) {
    if (value.time_zone !== "Asia/Kolkata") {
      throw new ApiError(
        422,
        "INVALID_TIME_ZONE",
        "The current listing flow supports Asia/Kolkata.",
      );
    }
    result.time_zone = "Asia/Kolkata";
  }

  if ("latitude" in value || "longitude" in value) {
    if (!("latitude" in value) || !("longitude" in value)) {
      throw new ApiError(
        400,
        "INVALID_LISTING_LOCATION",
        "Provide both latitude and longitude, or leave both unset.",
      );
    }

    const latitude = parseCoordinate(value.latitude, -90, 90, "latitude");
    const longitude = parseCoordinate(value.longitude, -180, 180, "longitude");
    if ((latitude === null) !== (longitude === null)) {
      throw new ApiError(
        422,
        "INVALID_LISTING_LOCATION",
        "Latitude and longitude must both be set or both be empty.",
      );
    }
    result.latitude = latitude;
    result.longitude = longitude;
  }

  if ("vehicle_types" in value) {
    const types = value.vehicle_types;
    if (
      !Array.isArray(types) ||
      types.some((type) =>
        typeof type !== "string" || !vehicleTypes.has(type)
      ) ||
      new Set(types).size !== types.length
    ) {
      throw new ApiError(
        422,
        "INVALID_LISTING_VEHICLES",
        "Choose each supported vehicle type at most once.",
      );
    }
    result.vehicle_types = types;
  }

  if ("hours" in value) {
    result.hours = parseHours(value.hours);
  }

  return result;
}

function parsePositiveDecimal(value: unknown, field: string): number | null {
  if (value === null) {
    return null;
  }
  if (typeof value !== "number" || !Number.isFinite(value)) {
    throw new ApiError(
      400,
      "INVALID_LISTING_FIELDS",
      `${field} must be a number or null.`,
    );
  }
  if (value <= 0 || value > 999.99) {
    throw new ApiError(
      422,
      "INVALID_DIMENSIONS",
      `${field} must be greater than zero and at most 999.99 metres.`,
    );
  }
  if (Math.abs(value * 100 - Math.round(value * 100)) > 1e-8) {
    throw new ApiError(
      422,
      "INVALID_DIMENSIONS",
      `${field} may have at most two decimal places.`,
    );
  }
  return value;
}

function parseCoordinate(
  value: unknown,
  minimum: number,
  maximum: number,
  field: string,
): number | null {
  if (value === null) {
    return null;
  }
  if (typeof value !== "number" || !Number.isFinite(value)) {
    throw new ApiError(
      400,
      "INVALID_LISTING_LOCATION",
      `${field} must be a number or null.`,
    );
  }
  if (value < minimum || value > maximum) {
    throw new ApiError(
      422,
      "INVALID_LISTING_LOCATION",
      `${field} is out of range.`,
    );
  }
  return value;
}

function parseHours(value: unknown): ListingHourInput[] {
  if (!Array.isArray(value)) {
    throw new ApiError(400, "INVALID_LISTING_HOURS", "hours must be an array.");
  }

  const seenWeekdays = new Set<number>();
  return value.map((entry: unknown) => {
    if (
      !isRecord(entry) ||
      Object.keys(entry).some((key) =>
        !["weekday", "opens_at", "closes_at"].includes(key)
      )
    ) {
      throw new ApiError(
        400,
        "INVALID_LISTING_HOURS",
        "Each hours entry must be an object.",
      );
    }

    const { weekday, opens_at, closes_at } = entry;
    if (
      typeof weekday !== "number" || !Number.isInteger(weekday) ||
      weekday < 1 || weekday > 7 ||
      typeof opens_at !== "string" || !timePattern.test(opens_at) ||
      typeof closes_at !== "string" || !timePattern.test(closes_at)
    ) {
      throw new ApiError(
        422,
        "INVALID_LISTING_HOURS",
        "Hours require an ISO weekday and valid 24-hour HH:MM times.",
      );
    }

    if (seenWeekdays.has(weekday) || opens_at >= closes_at) {
      throw new ApiError(
        422,
        "INVALID_LISTING_HOURS",
        "Each weekday may appear once and closing time must follow opening time.",
      );
    }
    seenWeekdays.add(weekday);
    return { weekday, opens_at, closes_at };
  });
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
