import { assertEquals, assertThrows } from "jsr:@std/assert@1";
import { ApiError } from "./listing_draft_validation.ts";
import {
  parseDocumentReviewInput,
  parseReviewInput,
  parseStatusFilter,
  parseSuspendInput,
} from "./admin_review_validation.ts";

Deno.test("parseStatusFilter accepts valid status or null", () => {
  assertEquals(parseStatusFilter(null), null);
  assertEquals(parseStatusFilter("pending"), "PENDING");
  assertThrows(
    () => parseStatusFilter("UNKNOWN"),
    ApiError,
    "Status filter",
  );
});

Deno.test("parseReviewInput requires decision and reason", () => {
  assertEquals(
    parseReviewInput({ decision: "APPROVE", reason: "  Looks complete  " }),
    { decision: "APPROVE", reason: "Looks complete" },
  );
  assertThrows(
    () => parseReviewInput({ decision: "REJECT", reason: "   " }),
    ApiError,
    "reason",
  );
});

Deno.test("parseDocumentReviewInput validates ACCEPT/REJECT", () => {
  assertEquals(parseDocumentReviewInput({ decision: "ACCEPT" }), {
    decision: "ACCEPT",
  });
  assertThrows(
    () => parseDocumentReviewInput({ decision: "MAYBE" }),
    ApiError,
    "ACCEPT or REJECT",
  );
});

Deno.test("parseSuspendInput requires non-empty reason", () => {
  assertEquals(parseSuspendInput({ reason: "Operational review" }), {
    reason: "Operational review",
  });
  assertThrows(
    () => parseSuspendInput({ reason: "" }),
    ApiError,
    "reason",
  );
});
