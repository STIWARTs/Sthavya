import { assertEquals, assertThrows } from "jsr:@std/assert@1";
import { ApiError } from "./listing_draft_validation.ts";
import {
  parseDocumentInput,
  parsePhotoInput,
  parseSubmitInput,
} from "./listing_submission_validation.ts";

const listingId = "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02";

Deno.test("parsePhotoInput accepts scoped path and valid order", () => {
  const parsed = parsePhotoInput(
    { storage_path: `${listingId}/photos/1.jpg`, display_order: 1 },
    listingId,
  );
  assertEquals(parsed.display_order, 1);
});

Deno.test("parsePhotoInput rejects out-of-range order", () => {
  assertThrows(
    () =>
      parsePhotoInput(
        { storage_path: `${listingId}/photos/6.jpg`, display_order: 6 },
        listingId,
      ),
    ApiError,
    "display_order",
  );
});

Deno.test("parsePhotoInput rejects path outside listing folder", () => {
  assertThrows(
    () =>
      parsePhotoInput(
        { storage_path: "other-listing/photos/1.jpg", display_order: 1 },
        listingId,
      ),
    ApiError,
    "storage folder",
  );
});

Deno.test("parseDocumentInput validates document_type", () => {
  const parsed = parseDocumentInput(
    {
      storage_path: `${listingId}/documents/demo.pdf`,
      document_type: "AUTHORITY",
    },
    listingId,
  );
  assertEquals(parsed.document_type, "AUTHORITY");
  assertThrows(
    () =>
      parseDocumentInput(
        {
          storage_path: `${listingId}/documents/demo.pdf`,
          document_type: "PASSPORT",
        },
        listingId,
      ),
    ApiError,
    "AUTHORITY",
  );
});

Deno.test("parseSubmitInput requires explicit authority_declared true", () => {
  assertEquals(parseSubmitInput({ authority_declared: true }), {
    authority_declared: true,
  });
  assertThrows(
    () => parseSubmitInput({ authority_declared: false }),
    ApiError,
    "authority declaration",
  );
});
