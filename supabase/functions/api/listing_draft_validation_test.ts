import {
  ApiError,
  parseListingDraftInput,
} from "./listing_draft_validation.ts";

Deno.test("incomplete drafts are accepted", () => {
  const parsed = parseListingDraftInput({});
  assert(JSON.stringify(parsed) === "{}", "empty draft should stay empty");
});

Deno.test("valid listing fields are normalized for persistence", () => {
  const parsed = parseListingDraftInput({
    title: "  DEMO Covered Bay  ",
    length_m: 5,
    width_m: 2.5,
    hourly_rate_paise: 3000,
    vehicle_types: ["SEDAN", "HATCHBACK"],
    latitude: 21.25,
    longitude: 81.63,
    hours: [{ weekday: 1, opens_at: "09:00", closes_at: "20:00" }],
  });

  assert(parsed.title === "DEMO Covered Bay", "text should be trimmed");
  assert(
    parsed.length_m === 5 && parsed.width_m === 2.5,
    "dimensions should persist",
  );
  assert(parsed.vehicle_types?.length === 2, "vehicle types should persist");
  assert(parsed.hours?.[0]?.weekday === 1, "weekly hours should persist");
  assert(
    parsed.latitude === 21.25 && parsed.longitude === 81.63,
    "location should persist",
  );
});

Deno.test("invalid dimensions are rejected", () => {
  expectApiError(
    () => parseListingDraftInput({ length_m: 0 }),
    "INVALID_DIMENSIONS",
  );
  expectApiError(
    () => parseListingDraftInput({ width_m: 2.555 }),
    "INVALID_DIMENSIONS",
  );
});

Deno.test("invalid weekly hours are rejected", () => {
  expectApiError(
    () =>
      parseListingDraftInput({
        hours: [{ weekday: 1, opens_at: "20:00", closes_at: "09:00" }],
      }),
    "INVALID_LISTING_HOURS",
  );
  expectApiError(
    () =>
      parseListingDraftInput({
        hours: [
          { weekday: 1, opens_at: "09:00", closes_at: "20:00" },
          { weekday: 1, opens_at: "10:00", closes_at: "18:00" },
        ],
      }),
    "INVALID_LISTING_HOURS",
  );
});

Deno.test("location coordinates must be paired and in range", () => {
  expectApiError(
    () => parseListingDraftInput({ latitude: 21.25 }),
    "INVALID_LISTING_LOCATION",
  );
  expectApiError(
    () => parseListingDraftInput({ latitude: 91, longitude: 81 }),
    "INVALID_LISTING_LOCATION",
  );
});

Deno.test("vehicle types must be supported and unique", () => {
  expectApiError(
    () => parseListingDraftInput({ vehicle_types: ["BICYCLE"] }),
    "INVALID_LISTING_VEHICLES",
  );
  expectApiError(
    () => parseListingDraftInput({ vehicle_types: ["SEDAN", "SEDAN"] }),
    "INVALID_LISTING_VEHICLES",
  );
});

function expectApiError(action: () => unknown, code: string): void {
  try {
    action();
  } catch (error) {
    assert(error instanceof ApiError, "expected ApiError");
    assert(error.code === code, `expected ${code}, got ${error.code}`);
    return;
  }
  throw new Error(`expected ${code} to be thrown`);
}

function assert(condition: boolean, message: string): asserts condition {
  if (!condition) {
    throw new Error(message);
  }
}
