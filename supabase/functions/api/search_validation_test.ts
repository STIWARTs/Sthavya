import { assertEquals, assertThrows } from "jsr:@std/assert@1";
import { ApiError } from "./listing_draft_validation.ts";
import { parseSearchQuery } from "./search_validation.ts";

Deno.test("parseSearchQuery parses valid Raipur query with defaults", () => {
  const params = new URLSearchParams({
    lat: "21.2414",
    lng: "81.6487",
    start_at: "2027-01-04T10:00:00+05:30",
    end_at: "2027-01-04T11:30:00+05:30",
    vehicle_type: "sedan",
  });
  const parsed = parseSearchQuery(params);
  assertEquals(parsed.radius_m, 3000);
  assertEquals(parsed.sort, "NEAREST");
  assertEquals(parsed.vehicle_type, "SEDAN");
});

Deno.test("parseSearchQuery rejects invalid radius", () => {
  const params = new URLSearchParams({
    lat: "21.2414",
    lng: "81.6487",
    start_at: "2027-01-04T10:00:00+05:30",
    end_at: "2027-01-04T11:00:00+05:30",
    vehicle_type: "SEDAN",
    radius_m: "2500",
  });
  assertThrows(() => parseSearchQuery(params), ApiError, "radius_m");
});

Deno.test("parseSearchQuery rejects timestamp without offset", () => {
  const params = new URLSearchParams({
    lat: "21.2414",
    lng: "81.6487",
    start_at: "2027-01-04T10:00:00",
    end_at: "2027-01-04T11:00:00+05:30",
    vehicle_type: "SEDAN",
  });
  assertThrows(() => parseSearchQuery(params), ApiError, "offset");
});
