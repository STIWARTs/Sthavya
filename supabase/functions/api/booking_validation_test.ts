import { assertEquals, assertThrows } from "jsr:@std/assert@1";
import { ApiError } from "./listing_draft_validation.ts";
import {
  parseCancelBookingInput,
  parseCheckInInput,
  parseCreateBookingInput,
} from "./booking_validation.ts";

Deno.test("parseCreateBookingInput accepts valid request", () => {
  const parsed = parseCreateBookingInput({
    request_id: "4efb8bb8-e29a-49d4-9f02-c0a334624b35",
    listing_id: "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02",
    start_at: "2027-01-04T10:00:00+05:30",
    end_at: "2027-01-04T11:30:00+05:30",
    vehicle_type: "sedan",
    expected_amount_paise: 6000,
  });
  assertEquals(parsed.vehicle_type, "SEDAN");
  assertEquals(parsed.expected_amount_paise, 6000);
});

Deno.test("parseCancelBookingInput requires non-empty reason", () => {
  assertThrows(
    () => parseCancelBookingInput({ reason: "   " }),
    ApiError,
    "reason",
  );
});

Deno.test("parseCheckInInput validates UUID booking_code", () => {
  assertEquals(
    parseCheckInInput({ booking_code: "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02" }),
    { booking_code: "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02" },
  );
});
