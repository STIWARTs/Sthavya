import { ApiError } from "./listing_draft_validation.ts";

const allowedDocumentTypes = new Set(["AUTHORITY", "OWNERSHIP", "OTHER"]);

export type PhotoInput = {
  storage_path: string;
  display_order: number;
};

export type DocumentInput = {
  storage_path: string;
  document_type: "AUTHORITY" | "OWNERSHIP" | "OTHER";
};

export type SubmitInput = {
  authority_declared: true;
};

export function parsePhotoInput(body: unknown, listingId: string): PhotoInput {
  const record = assertObject(body, "INVALID_PHOTO");
  const path = parseStoragePath(record.storage_path, listingId);
  const order = record.display_order;
  if (
    typeof order !== "number" ||
    !Number.isInteger(order) ||
    order < 1 ||
    order > 5
  ) {
    throw new ApiError(
      422,
      "INVALID_PHOTO",
      "Photo display_order must be an integer from 1 to 5.",
    );
  }
  return { storage_path: path, display_order: order };
}

export function parseDocumentInput(
  body: unknown,
  listingId: string,
): DocumentInput {
  const record = assertObject(body, "INVALID_DOCUMENT");
  const path = parseStoragePath(record.storage_path, listingId);
  const type = record.document_type;
  if (typeof type !== "string" || !allowedDocumentTypes.has(type)) {
    throw new ApiError(
      422,
      "INVALID_DOCUMENT",
      "Document type must be AUTHORITY, OWNERSHIP, or OTHER.",
    );
  }
  return {
    storage_path: path,
    document_type: type as DocumentInput["document_type"],
  };
}

export function parseSubmitInput(body: unknown): SubmitInput {
  const record = assertObject(body, "AUTHORITY_REQUIRED");
  if (record.authority_declared !== true) {
    throw new ApiError(
      422,
      "AUTHORITY_REQUIRED",
      "Confirm the authority declaration before submitting.",
    );
  }
  return { authority_declared: true };
}

function parseStoragePath(value: unknown, listingId: string): string {
  if (typeof value !== "string") {
    throw new ApiError(
      422,
      "INVALID_STORAGE_PATH",
      "storage_path must be a non-empty string.",
    );
  }
  const trimmed = value.trim();
  if (
    trimmed === "" ||
    !trimmed.startsWith(`${listingId}/`) ||
    trimmed.includes("..")
  ) {
    throw new ApiError(
      422,
      "INVALID_STORAGE_PATH",
      "storage_path must stay inside this listing's storage folder.",
    );
  }
  return trimmed;
}

function assertObject(body: unknown, code: string): Record<string, unknown> {
  if (typeof body !== "object" || body === null || Array.isArray(body)) {
    throw new ApiError(400, code, "The request body must be a JSON object.");
  }
  return body as Record<string, unknown>;
}
