import {
  parseDocumentReviewInput,
  parseReviewInput,
  parseStatusFilter,
  parseSuspendInput,
} from "./admin_review_validation.ts";
import {
  parseBookingStatusFilter,
  parseCancelBookingInput,
  parseCheckInInput,
  parseCreateBookingInput,
} from "./booking_validation.ts";
import {
  ApiError,
  parseListingDraftInput,
} from "./listing_draft_validation.ts";
import { parseSearchQuery } from "./search_validation.ts";
import {
  parseDocumentInput,
  parsePhotoInput,
  parseSubmitInput,
} from "./listing_submission_validation.ts";

type BackendErrorBody = {
  code?: string;
  message?: string;
};

type OwnerProfile = {
  account_type: string;
};

const corsHeaders = {
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, PATCH, DELETE, OPTIONS",
  "Access-Control-Allow-Origin": "*",
};

Deno.serve(handleRequest);

async function handleRequest(request: Request): Promise<Response> {
  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders });
  }

  try {
    const route = matchRoute(new URL(request.url));
    if (isAdminRoute(route)) {
      const adminId = await requireRole(request, "ADMIN");
      return await handleAdminRoute(request, route, adminId);
    }

    if (route.kind === "public_listings" && request.method === "GET") {
      await requireAnyAccount(request);
      return await handleSearchListings(request);
    }

    if (route.kind === "public_listing" && request.method === "GET") {
      await requireAnyAccount(request);
      const url = new URL(request.url);
      const detail = await rpc("get_public_listing_detail", {
        p_listing_id: route.id,
        p_start_at: url.searchParams.get("start_at"),
        p_end_at: url.searchParams.get("end_at"),
      });
      if (detail === null) {
        throw new ApiError(404, "LISTING_NOT_FOUND", "Listing not found.");
      }
      return jsonResponse({ data: detail });
    }

    if (route.kind === "bookings" && request.method === "POST") {
      const driverId = await requireAnyAccount(request);
      const input = parseCreateBookingInput(await readJson(request));
      const rows = await rpc("create_booking", {
        p_driver_id: driverId,
        p_request_id: input.request_id,
        p_listing_id: input.listing_id,
        p_start_at: input.start_at,
        p_end_at: input.end_at,
        p_vehicle_type: input.vehicle_type,
        p_expected_amount_paise: input.expected_amount_paise,
      }) as Array<Record<string, unknown>>;
      const booking = rows[0];
      const status = booking?.replayed === true ? 200 : 201;
      return jsonResponse({ data: booking }, status);
    }

    if (route.kind === "bookings" && request.method === "GET") {
      const driverId = await requireAnyAccount(request);
      const url = new URL(request.url);
      const status = parseBookingStatusFilter(url.searchParams.get("status"));
      const limit = parsePaginationValue(url.searchParams.get("limit"), 20, 100);
      const offset = parsePaginationValue(
        url.searchParams.get("offset"),
        0,
        2_147_483_647,
      );
      const rows = await rpc("list_driver_bookings", {
        p_driver_id: driverId,
        p_status: status,
        p_limit: limit + 1,
        p_offset: offset,
      });
      if (!Array.isArray(rows)) {
        throw new Error("Invalid booking list response.");
      }
      return jsonResponse({
        data: rows.slice(0, limit),
        next_offset: rows.length > limit ? offset + limit : null,
      });
    }

    if (route.kind === "booking" && request.method === "GET") {
      const actorId = await requireAnyAccount(request);
      const booking = await rpc("get_booking_detail", {
        p_actor_id: actorId,
        p_booking_id: route.id,
      });
      return jsonResponse({ data: booking });
    }

    if (route.kind === "booking_cancel" && request.method === "POST") {
      const driverId = await requireAnyAccount(request);
      const input = parseCancelBookingInput(await readJson(request));
      const cancelled = await rpc("cancel_booking", {
        p_driver_id: driverId,
        p_booking_id: route.id,
        p_reason: input.reason,
      });
      return jsonResponse({ data: cancelled });
    }

    if (route.kind === "owner_bookings" && request.method === "GET") {
      const ownerId = await requireRole(request, "OWNER");
      const url = new URL(request.url);
      const status = parseBookingStatusFilter(url.searchParams.get("status"));
      const limit = parsePaginationValue(url.searchParams.get("limit"), 20, 100);
      const offset = parsePaginationValue(
        url.searchParams.get("offset"),
        0,
        2_147_483_647,
      );
      const rows = await rpc("list_owner_bookings", {
        p_owner_id: ownerId,
        p_status: status,
        p_limit: limit + 1,
        p_offset: offset,
      });
      if (!Array.isArray(rows)) {
        throw new Error("Invalid owner booking list response.");
      }
      return jsonResponse({
        data: rows.slice(0, limit),
        next_offset: rows.length > limit ? offset + limit : null,
      });
    }

    if (route.kind === "owner_booking_check_in" && request.method === "POST") {
      const actorId = await requireAnyAccount(request);
      const input = parseCheckInInput(await readJson(request));
      const updated = await rpc("check_in_booking", {
        p_actor_id: actorId,
        p_booking_id: route.id,
        p_booking_code: input.booking_code,
      });
      return jsonResponse({ data: updated });
    }

    if (route.kind === "owner_booking_complete" && request.method === "POST") {
      const actorId = await requireAnyAccount(request);
      const updated = await rpc("complete_booking", {
        p_actor_id: actorId,
        p_booking_id: route.id,
      });
      return jsonResponse({ data: updated });
    }

    if (route.kind === "owner_booking_no_show" && request.method === "POST") {
      const actorId = await requireAnyAccount(request);
      const updated = await rpc("mark_booking_no_show", {
        p_actor_id: actorId,
        p_booking_id: route.id,
      });
      return jsonResponse({ data: updated });
    }

    const actorId = await requireRole(request, "OWNER");

    if (route.kind === "collection" && request.method === "GET") {
      return await listOwnerDrafts(request, actorId);
    }

    if (route.kind === "collection" && request.method === "POST") {
      const fields = parseListingDraftInput(await readJson(request));
      const saved = await saveDraft(actorId, null, fields);
      return jsonResponse({ data: saved }, 201);
    }

    if (route.kind === "item" && request.method === "GET") {
      const draft = await rpc("get_owner_listing_draft", {
        p_owner_id: actorId,
        p_listing_id: route.id,
      });
      if (draft === null) {
        throw new ApiError(
          404,
          "LISTING_NOT_FOUND",
          "This listing is not available to your account.",
        );
      }
      return jsonResponse({ data: draft });
    }

    if (route.kind === "item" && request.method === "PATCH") {
      const fields = parseListingDraftInput(await readJson(request));
      const saved = await saveDraft(actorId, route.id, fields);
      return jsonResponse({ data: saved });
    }

    if (route.kind === "submit" && request.method === "POST") {
      const input = parseSubmitInput(await readJson(request));
      const submitted = await rpc("submit_owner_listing", {
        p_owner_id: actorId,
        p_listing_id: route.id,
        p_authority_declared: input.authority_declared,
      });
      return jsonResponse({ data: submitted });
    }

    if (route.kind === "photos" && request.method === "POST") {
      const input = parsePhotoInput(await readJson(request), route.id);
      const photo = await rpc("add_owner_listing_photo", {
        p_owner_id: actorId,
        p_listing_id: route.id,
        p_storage_path: input.storage_path,
        p_display_order: input.display_order,
      });
      return jsonResponse({ data: photo }, 201);
    }

    if (route.kind === "photo" && request.method === "DELETE") {
      const deleted = await rpc("delete_owner_listing_photo", {
        p_owner_id: actorId,
        p_listing_id: route.id,
        p_photo_id: route.photoId,
      });
      return jsonResponse({ data: deleted });
    }

    if (route.kind === "documents" && request.method === "POST") {
      const input = parseDocumentInput(await readJson(request), route.id);
      const document = await rpc("add_owner_listing_document", {
        p_owner_id: actorId,
        p_listing_id: route.id,
        p_storage_path: input.storage_path,
        p_document_type: input.document_type,
      });
      return jsonResponse({ data: document }, 201);
    }

    if (route.kind === "document" && request.method === "DELETE") {
      const deleted = await rpc("delete_owner_listing_document", {
        p_owner_id: actorId,
        p_listing_id: route.id,
        p_document_id: route.documentId,
      });
      return jsonResponse({ data: deleted });
    }

    throw new ApiError(
      405,
      "METHOD_NOT_ALLOWED",
      "This method is not supported for the listing route.",
    );
  } catch (error) {
    if (error instanceof ApiError) {
      return jsonResponse(
        { error: { code: error.code, message: error.message } },
        error.status,
      );
    }

    console.error("Listing API request failed.", error);
    return jsonResponse(
      {
        error: {
          code: "INTERNAL_ERROR",
          message: "The request could not be completed.",
        },
      },
      500,
    );
  }
}

type AdminRoute =
  | { kind: "admin_listings" }
  | { kind: "admin_listing"; id: string }
  | { kind: "admin_review"; id: string }
  | { kind: "admin_document_review"; id: string; documentId: string }
  | { kind: "admin_suspend"; id: string };

type Route =
  | AdminRoute
  | { kind: "public_listings" }
  | { kind: "public_listing"; id: string }
  | { kind: "bookings" }
  | { kind: "booking"; id: string }
  | { kind: "booking_cancel"; id: string }
  | { kind: "owner_bookings" }
  | { kind: "owner_booking_check_in"; id: string }
  | { kind: "owner_booking_complete"; id: string }
  | { kind: "owner_booking_no_show"; id: string }
  | { kind: "collection" }
  | { kind: "item"; id: string }
  | { kind: "submit"; id: string }
  | { kind: "photos"; id: string }
  | { kind: "photo"; id: string; photoId: string }
  | { kind: "documents"; id: string }
  | { kind: "document"; id: string; documentId: string };

function isAdminRoute(route: Route): route is AdminRoute {
  return route.kind.startsWith("admin_");
}

async function handleAdminRoute(
  request: Request,
  route: AdminRoute,
  adminId: string,
): Promise<Response> {
  if (route.kind === "admin_listings" && request.method === "GET") {
    const url = new URL(request.url);
    const status = parseStatusFilter(url.searchParams.get("status"));
    const limit = parsePaginationValue(url.searchParams.get("limit"), 20, 100);
    const offset = parsePaginationValue(
      url.searchParams.get("offset"),
      0,
      2_147_483_647,
    );
    const rows = await rpc("list_admin_listings", {
      p_admin_id: adminId,
      p_status: status,
      p_limit: limit + 1,
      p_offset: offset,
    });
    if (!Array.isArray(rows)) {
      throw new Error("The admin listing query returned an invalid response.");
    }
    const hasMore = rows.length > limit;
    return jsonResponse({
      data: rows.slice(0, limit),
      next_offset: hasMore ? offset + limit : null,
    });
  }

  if (route.kind === "admin_listing" && request.method === "GET") {
    const listing = await rpc("get_admin_listing", {
      p_admin_id: adminId,
      p_listing_id: route.id,
    });
    if (listing === null) {
      throw new ApiError(404, "LISTING_NOT_FOUND", "Listing not found.");
    }
    return jsonResponse({ data: listing });
  }

  if (route.kind === "admin_review" && request.method === "POST") {
    const input = parseReviewInput(await readJson(request));
    const updated = await rpc("review_admin_listing", {
      p_admin_id: adminId,
      p_listing_id: route.id,
      p_decision: input.decision,
      p_reason: input.reason,
    });
    return jsonResponse({ data: updated });
  }

  if (route.kind === "admin_document_review" && request.method === "POST") {
    const input = parseDocumentReviewInput(await readJson(request));
    const updated = await rpc("review_admin_document", {
      p_admin_id: adminId,
      p_listing_id: route.id,
      p_document_id: route.documentId,
      p_decision: input.decision,
    });
    return jsonResponse({ data: updated });
  }

  if (route.kind === "admin_suspend" && request.method === "POST") {
    const input = parseSuspendInput(await readJson(request));
    const updated = await rpc("suspend_admin_listing", {
      p_admin_id: adminId,
      p_listing_id: route.id,
      p_reason: input.reason,
    });
    return jsonResponse({ data: updated });
  }

  throw new ApiError(
    405,
    "METHOD_NOT_ALLOWED",
    "This method is not supported for the admin route.",
  );
}

function matchRoute(url: URL): Route {
  const path = url.pathname.replace(/^\/(?:functions\/v1\/)?api(?=\/|$)/, "");
  if (path === "/v1/bookings") {
    return { kind: "bookings" };
  }

  const bookingCancelMatch = path.match(/^\/v1\/bookings\/([^/]+)\/cancel$/);
  if (bookingCancelMatch !== null) {
    return {
      kind: "booking_cancel",
      id: requireUuid(bookingCancelMatch[1], "INVALID_BOOKING_ID", "Booking ID must be a UUID."),
    };
  }

  const bookingItemMatch = path.match(/^\/v1\/bookings\/([^/]+)$/);
  if (bookingItemMatch !== null) {
    return {
      kind: "booking",
      id: requireUuid(bookingItemMatch[1], "INVALID_BOOKING_ID", "Booking ID must be a UUID."),
    };
  }

  if (path === "/v1/owner/bookings") {
    return { kind: "owner_bookings" };
  }

  const checkInMatch = path.match(/^\/v1\/owner\/bookings\/([^/]+)\/check-in$/);
  if (checkInMatch !== null) {
    return {
      kind: "owner_booking_check_in",
      id: requireUuid(checkInMatch[1], "INVALID_BOOKING_ID", "Booking ID must be a UUID."),
    };
  }

  const completeMatch = path.match(/^\/v1\/owner\/bookings\/([^/]+)\/complete$/);
  if (completeMatch !== null) {
    return {
      kind: "owner_booking_complete",
      id: requireUuid(completeMatch[1], "INVALID_BOOKING_ID", "Booking ID must be a UUID."),
    };
  }

  const noShowMatch = path.match(/^\/v1\/owner\/bookings\/([^/]+)\/no-show$/);
  if (noShowMatch !== null) {
    return {
      kind: "owner_booking_no_show",
      id: requireUuid(noShowMatch[1], "INVALID_BOOKING_ID", "Booking ID must be a UUID."),
    };
  }

  if (path === "/v1/listings") {
    return { kind: "public_listings" };
  }

  const publicItemMatch = path.match(/^\/v1\/listings\/([^/]+)$/);
  if (publicItemMatch !== null) {
    return {
      kind: "public_listing",
      id: requireUuid(
        publicItemMatch[1],
        "INVALID_LISTING_ID",
        "The listing ID must be a UUID.",
      ),
    };
  }

  if (path === "/v1/admin/listings") {
    return { kind: "admin_listings" };
  }

  const adminReviewMatch = path.match(/^\/v1\/admin\/listings\/([^/]+)\/review$/);
  if (adminReviewMatch !== null) {
    return {
      kind: "admin_review",
      id: requireUuid(adminReviewMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID."),
    };
  }

  const adminDocReviewMatch = path.match(
    /^\/v1\/admin\/listings\/([^/]+)\/documents\/([^/]+)\/review$/,
  );
  if (adminDocReviewMatch !== null) {
    return {
      kind: "admin_document_review",
      id: requireUuid(adminDocReviewMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID."),
      documentId: requireUuid(adminDocReviewMatch[2], "INVALID_DOCUMENT_ID", "The document ID must be a UUID."),
    };
  }

  const adminSuspendMatch = path.match(/^\/v1\/admin\/listings\/([^/]+)\/suspend$/);
  if (adminSuspendMatch !== null) {
    return {
      kind: "admin_suspend",
      id: requireUuid(adminSuspendMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID."),
    };
  }

  const adminItemMatch = path.match(/^\/v1\/admin\/listings\/([^/]+)$/);
  if (adminItemMatch !== null) {
    return {
      kind: "admin_listing",
      id: requireUuid(adminItemMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID."),
    };
  }

  if (path === "/v1/owner/listings") {
    return { kind: "collection" };
  }

  const submitMatch = path.match(/^\/v1\/owner\/listings\/([^/]+)\/submit$/);
  if (submitMatch !== null) {
    return { kind: "submit", id: requireUuid(submitMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID.") };
  }

  const photosMatch = path.match(/^\/v1\/owner\/listings\/([^/]+)\/photos$/);
  if (photosMatch !== null) {
    return { kind: "photos", id: requireUuid(photosMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID.") };
  }

  const photoMatch = path.match(/^\/v1\/owner\/listings\/([^/]+)\/photos\/([^/]+)$/);
  if (photoMatch !== null) {
    return {
      kind: "photo",
      id: requireUuid(photoMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID."),
      photoId: requireUuid(photoMatch[2], "INVALID_PHOTO_ID", "The photo ID must be a UUID."),
    };
  }

  const documentsMatch = path.match(/^\/v1\/owner\/listings\/([^/]+)\/documents$/);
  if (documentsMatch !== null) {
    return { kind: "documents", id: requireUuid(documentsMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID.") };
  }

  const documentMatch = path.match(/^\/v1\/owner\/listings\/([^/]+)\/documents\/([^/]+)$/);
  if (documentMatch !== null) {
    return {
      kind: "document",
      id: requireUuid(documentMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID."),
      documentId: requireUuid(documentMatch[2], "INVALID_DOCUMENT_ID", "The document ID must be a UUID."),
    };
  }

  const itemMatch = path.match(/^\/v1\/owner\/listings\/([^/]+)$/);
  if (itemMatch === null) {
    throw new ApiError(
      404,
      "NOT_FOUND",
      "The requested API route was not found.",
    );
  }

  return {
    kind: "item",
    id: requireUuid(itemMatch[1], "INVALID_LISTING_ID", "The listing ID must be a UUID."),
  };
}

function requireUuid(value: string, code: string, message: string): string {
  if (!isUuid(value)) {
    throw new ApiError(400, code, message);
  }
  return value;
}

async function handleSearchListings(request: Request): Promise<Response> {
  const url = new URL(request.url);
  const query = parseSearchQuery(url.searchParams);
  const limit = parsePaginationValue(url.searchParams.get("limit"), 20, 100);
  const offset = parsePaginationValue(
    url.searchParams.get("offset"),
    0,
    2_147_483_647,
  );
  const rows = await rpc("search_available_listings", {
    p_lat: query.lat,
    p_lng: query.lng,
    p_start_at: query.start_at,
    p_end_at: query.end_at,
    p_vehicle_type: query.vehicle_type,
    p_radius_m: query.radius_m,
    p_min_hourly_rate_paise: query.min_hourly_rate_paise,
    p_max_hourly_rate_paise: query.max_hourly_rate_paise,
    p_parking_type: query.parking_type,
    p_sort: query.sort,
    p_limit: limit + 1,
    p_offset: offset,
  });
  if (!Array.isArray(rows)) {
    throw new Error("The search query returned an invalid response.");
  }
  const hasMore = rows.length > limit;
  return jsonResponse({
    data: rows.slice(0, limit),
    next_offset: hasMore ? offset + limit : null,
  });
}

async function requireAnyAccount(request: Request): Promise<string> {
  const authorization = request.headers.get("authorization");
  const token = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (token === undefined) {
    throw new ApiError(401, "UNAUTHENTICATED", "Sign in to continue.");
  }
  const baseUrl = requiredEnvironment("SUPABASE_URL").replace(/\/+$/, "");
  const authResponse = await fetch(`${baseUrl}/auth/v1/user`, {
    headers: {
      apikey: requiredEnvironment("SUPABASE_ANON_KEY"),
      authorization: `Bearer ${token}`,
    },
  });
  if (authResponse.status === 401 || authResponse.status === 403) {
    throw new ApiError(401, "UNAUTHENTICATED", "Your session is not valid.");
  }
  if (!authResponse.ok) {
    throw new Error("Auth verification failed.");
  }
  const user = await authResponse.json() as { id?: unknown };
  if (typeof user.id !== "string" || !isUuid(user.id)) {
    throw new ApiError(401, "UNAUTHENTICATED", "Your session is not valid.");
  }
  return user.id;
}

async function requireRole(
  request: Request,
  expectedRole: "OWNER" | "ADMIN",
): Promise<string> {
  const authorization = request.headers.get("authorization");
  const token = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (token === undefined) {
    throw new ApiError(401, "UNAUTHENTICATED", "Sign in to continue.");
  }

  const baseUrl = requiredEnvironment("SUPABASE_URL").replace(/\/+$/, "");
  const authResponse = await fetch(`${baseUrl}/auth/v1/user`, {
    headers: {
      apikey: requiredEnvironment("SUPABASE_ANON_KEY"),
      authorization: `Bearer ${token}`,
    },
  });
  if (authResponse.status === 401 || authResponse.status === 403) {
    throw new ApiError(401, "UNAUTHENTICATED", "Your session is not valid.");
  }
  if (!authResponse.ok) {
    console.error("Auth verification failed.", authResponse.status);
    throw new Error("Auth verification failed.");
  }

  const user = await authResponse.json() as { id?: unknown };
  if (typeof user.id !== "string" || !isUuid(user.id)) {
    throw new ApiError(401, "UNAUTHENTICATED", "Your session is not valid.");
  }

  const profiles = await backendRequest(
    `profiles?select=account_type&id=eq.${encodeURIComponent(user.id)}&limit=1`,
  ) as OwnerProfile[];
  if (profiles[0]?.account_type !== expectedRole) {
    throw new ApiError(
      403,
      expectedRole === "ADMIN" ? "ADMIN_REQUIRED" : "OWNER_REQUIRED",
      expectedRole === "ADMIN"
        ? "Only administrator accounts can access review routes."
        : "Only owner accounts can manage listings.",
    );
  }
  return user.id;
}

async function listOwnerDrafts(
  request: Request,
  ownerId: string,
): Promise<Response> {
  const url = new URL(request.url);
  const limit = parsePaginationValue(url.searchParams.get("limit"), 20, 100);
  const offset = parsePaginationValue(
    url.searchParams.get("offset"),
    0,
    2_147_483_647,
  );
  const rows = await rpc("list_owner_listing_drafts", {
    p_owner_id: ownerId,
    p_limit: limit + 1,
    p_offset: offset,
  });
  if (!Array.isArray(rows)) {
    throw new Error("The listing query returned an invalid response.");
  }

  const hasMore = rows.length > limit;
  return jsonResponse({
    data: rows.slice(0, limit),
    next_offset: hasMore ? offset + limit : null,
  });
}

async function saveDraft(
  ownerId: string,
  listingId: string | null,
  fields: Record<string, unknown>,
): Promise<unknown> {
  return await rpc("save_owner_listing_draft", {
    p_owner_id: ownerId,
    p_listing_id: listingId,
    p_fields: fields,
  });
}

async function rpc(
  name: string,
  body: Record<string, unknown>,
): Promise<unknown> {
  return await backendRequest(`rpc/${name}`, {
    method: "POST",
    body: JSON.stringify(body),
  });
}

async function backendRequest(
  path: string,
  init?: RequestInit,
): Promise<unknown> {
  const baseUrl = requiredEnvironment("SUPABASE_URL").replace(/\/+$/, "");
  const serviceRoleKey = requiredEnvironment("SUPABASE_SERVICE_ROLE_KEY");
  const headers = new Headers(init?.headers);
  headers.set("apikey", serviceRoleKey);
  headers.set("authorization", `Bearer ${serviceRoleKey}`);
  if (init?.body !== undefined) {
    headers.set("content-type", "application/json");
  }
  const response = await fetch(`${baseUrl}/rest/v1/${path}`, {
    ...init,
    headers,
  });

  const text = await response.text();
  let payload: unknown;
  if (text !== "") {
    try {
      payload = JSON.parse(text);
    } catch (error) {
      console.error("Supabase returned a non-JSON response.", error);
      throw new Error("Supabase returned an invalid response.");
    }
  }

  if (!response.ok) {
    const backendError = isRecord(payload) ? payload as BackendErrorBody : {};
    const mapped = mapBackendError(backendError);
    if (mapped !== null) {
      throw mapped;
    }
    console.error(
      "Supabase listing request failed.",
      response.status,
      backendError,
    );
    throw new Error("Supabase listing request failed.");
  }
  return payload;
}

function mapBackendError(error: BackendErrorBody): ApiError | null {
  switch (error.message ?? error.code) {
    case "OWNER_ACCOUNT_REQUIRED":
      return new ApiError(
        403,
        "OWNER_REQUIRED",
        "Only owner accounts can manage listings.",
      );
    case "LISTING_NOT_FOUND":
      return new ApiError(
        404,
        "LISTING_NOT_FOUND",
        "This listing is not available to your account.",
      );
    case "SLOT_UNAVAILABLE":
      return new ApiError(
        409,
        "SLOT_UNAVAILABLE",
        "This parking space is no longer available for the selected time.",
      );
    case "PRICE_CHANGED":
      return new ApiError(
        409,
        "PRICE_CHANGED",
        "The listing price has changed. Please review the updated quote.",
      );
    case "REQUEST_ID_REUSED":
      return new ApiError(
        409,
        "REQUEST_ID_REUSED",
        "This request ID was already used for a different booking.",
      );
    case "BOOKING_NOT_FOUND":
      return new ApiError(404, "BOOKING_NOT_FOUND", "Booking not found.");
    case "FORBIDDEN":
      return new ApiError(
        403,
        "FORBIDDEN",
        "You do not have permission to perform this action.",
      );
    case "BOOKING_CODE_MISMATCH":
    case "OUTSIDE_OPERATING_HOURS":
    case "VEHICLE_NOT_SUPPORTED":
    case "MINIMUM_DURATION_NOT_MET":
    case "BOOKING_MUST_BE_FUTURE":
    case "BOOKING_MUST_FIT_ONE_LOCAL_DAY":
    case "DRIVER_CANNOT_BOOK_OWN_LISTING":
    case "CANCELLATION_CUTOFF_PASSED":
    case "BOOKING_NOT_ENDED":
    case "LISTING_UNAVAILABLE":
      return new ApiError(
        422,
        error.message ?? error.code ?? "INVALID_BOOKING_REQUEST",
        "The booking request failed a scheduling rule.",
      );
    case "ADMIN_ACCOUNT_REQUIRED":
      return new ApiError(
        403,
        "ADMIN_REQUIRED",
        "Only administrator accounts can access review routes.",
      );
    case "INVALID_TRANSITION":
      return new ApiError(
        409,
        "INVALID_TRANSITION",
        "This action is not valid for the listing's current status.",
      );
    case "INVALID_REVIEW_DECISION":
    case "REVIEW_REASON_REQUIRED":
    case "INVALID_STATUS_FILTER":
      return new ApiError(
        422,
        error.message ?? error.code ?? "INVALID_REVIEW",
        "The review decision or reason is invalid.",
      );
    case "LISTING_NOT_EDITABLE":
      return new ApiError(
        409,
        "LISTING_NOT_EDITABLE",
        "This listing cannot be edited in its current state.",
      );
    case "PHOTO_NOT_FOUND":
      return new ApiError(
        404,
        "PHOTO_NOT_FOUND",
        "This photo was not found on the listing.",
      );
    case "DOCUMENT_NOT_FOUND":
      return new ApiError(
        404,
        "DOCUMENT_NOT_FOUND",
        "This attachment was not found on the listing.",
      );
    case "PHOTO_LIMIT_EXCEEDED":
      return new ApiError(
        422,
        "PHOTO_LIMIT_EXCEEDED",
        "A listing can have at most five photos.",
      );
    case "AUTHORITY_REQUIRED":
      return new ApiError(
        422,
        "AUTHORITY_REQUIRED",
        "Confirm the authority declaration before submitting.",
      );
    case "LISTING_INCOMPLETE":
      return new ApiError(
        422,
        "LISTING_INCOMPLETE",
        "Complete all required listing details, hours, vehicles and at least one photo before submitting.",
      );
    case "INVALID_STORAGE_PATH":
    case "INVALID_PHOTO":
    case "INVALID_DOCUMENT":
    case "INVALID_LISTING_FIELDS":
    case "INVALID_LISTING_LOCATION":
    case "INVALID_LISTING_VEHICLES":
    case "INVALID_LISTING_HOURS":
      return new ApiError(
        422,
        error.message ?? error.code ?? "INVALID_LISTING",
        "The listing fields are invalid.",
      );
  }

  if (
    error.code === "23514" || error.code === "22P02" || error.code === "22003"
  ) {
    return new ApiError(
      422,
      "INVALID_LISTING_FIELDS",
      "One or more listing values are outside the supported range.",
    );
  }
  return null;
}

async function readJson(request: Request): Promise<unknown> {
  try {
    return await request.json();
  } catch {
    throw new ApiError(
      400,
      "INVALID_JSON",
      "The request body must be valid JSON.",
    );
  }
}

function parsePaginationValue(
  value: string | null,
  defaultValue: number,
  maximum: number,
): number {
  if (value === null) {
    return defaultValue;
  }
  if (!/^\d+$/.test(value)) {
    throw new ApiError(
      400,
      "INVALID_PAGINATION",
      "Pagination values must be non-negative integers.",
    );
  }
  const parsed = Number(value);
  if (!Number.isSafeInteger(parsed) || parsed > maximum) {
    throw new ApiError(
      400,
      "INVALID_PAGINATION",
      "The pagination value is outside the supported range.",
    );
  }
  return parsed;
}

function requiredEnvironment(name: string): string {
  const value = Deno.env.get(name);
  if (value === undefined || value === "") {
    throw new Error(`Missing required environment variable: ${name}`);
  }
  return value;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isUuid(value: string): boolean {
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i
    .test(value);
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "content-type": "application/json; charset=utf-8",
    },
  });
}
