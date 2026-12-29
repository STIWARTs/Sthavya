import { ApiError } from "./listing_draft_validation.ts";

const allowedStatuses = new Set([
  "DRAFT",
  "PENDING",
  "APPROVED",
  "REJECTED",
  "SUSPENDED",
]);

export type ReviewInput = {
  decision: "APPROVE" | "REJECT";
  reason: string;
};

export type DocumentReviewInput = {
  decision: "ACCEPT" | "REJECT";
};

export type SuspendInput = {
  reason: string;
};

export function parseStatusFilter(value: string | null): string | null {
  if (value === null || value.trim() === "") {
    return null;
  }
  const normalized = value.trim().toUpperCase();
  if (!allowedStatuses.has(normalized)) {
    throw new ApiError(
      400,
      "INVALID_STATUS_FILTER",
      "Status filter must be DRAFT, PENDING, APPROVED, REJECTED, or SUSPENDED.",
    );
  }
  return normalized;
}

export function parseReviewInput(body: unknown): ReviewInput {
  const record = assertObject(body, "INVALID_REVIEW_DECISION");
  const decision = record.decision;
  if (decision !== "APPROVE" && decision !== "REJECT") {
    throw new ApiError(
      422,
      "INVALID_REVIEW_DECISION",
      "Decision must be APPROVE or REJECT.",
    );
  }
  return {
    decision,
    reason: parseReason(record.reason),
  };
}

export function parseDocumentReviewInput(body: unknown): DocumentReviewInput {
  const record = assertObject(body, "INVALID_REVIEW_DECISION");
  const decision = record.decision;
  if (decision !== "ACCEPT" && decision !== "REJECT") {
    throw new ApiError(
      422,
      "INVALID_REVIEW_DECISION",
      "Document decision must be ACCEPT or REJECT.",
    );
  }
  return { decision };
}

export function parseSuspendInput(body: unknown): SuspendInput {
  const record = assertObject(body, "REVIEW_REASON_REQUIRED");
  return {
    reason: parseReason(record.reason),
  };
}

function parseReason(value: unknown): string {
  if (typeof value !== "string" || value.trim() === "") {
    throw new ApiError(
      422,
      "REVIEW_REASON_REQUIRED",
      "Provide a reason for this review decision.",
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
