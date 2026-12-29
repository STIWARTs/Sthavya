import type {
  AdminApi,
  AdminListing,
  ListingDocument,
  ListingStatus,
} from "./types";

export function createEdgeAdminApi(
  baseUrl: string,
  getAccessToken: () => Promise<string | null>,
): AdminApi {
  const apiBase = `${baseUrl.replace(/\/+$/, "")}/functions/v1/api/v1/admin`;

  async function request<T>(path: string, init?: RequestInit): Promise<T> {
    const token = await getAccessToken();
    const headers = new Headers(init?.headers);
    headers.set("content-type", "application/json");
    if (token) {
      headers.set("authorization", `Bearer ${token}`);
    }
    const response = await fetch(`${apiBase}${path}`, { ...init, headers });
    const payload = (await response.json()) as {
      data?: T;
      error?: { code?: string; message?: string };
    };
    if (!response.ok || payload.data === undefined) {
      throw new Error(
        payload.error?.message ?? `Request failed (${response.status}).`,
      );
    }
    return payload.data;
  }

  return {
    async listListings(status?: ListingStatus): Promise<AdminListing[]> {
      const query = status ? `?status=${encodeURIComponent(status)}` : "";
      return request<AdminListing[]>(`/listings${query}`);
    },
    async reviewListing(
      id: string,
      decision: "APPROVE" | "REJECT",
      reason: string,
    ): Promise<AdminListing> {
      return request<AdminListing>(`/listings/${encodeURIComponent(id)}/review`, {
        method: "POST",
        body: JSON.stringify({ decision, reason }),
      });
    },
    async reviewDocument(
      listingId: string,
      documentId: string,
      decision: "ACCEPT" | "REJECT",
    ): Promise<ListingDocument> {
      return request<ListingDocument>(
        `/listings/${encodeURIComponent(listingId)}/documents/${encodeURIComponent(documentId)}/review`,
        {
          method: "POST",
          body: JSON.stringify({ decision }),
        },
      );
    },
    async suspendListing(id: string, reason: string): Promise<AdminListing> {
      return request<AdminListing>(
        `/listings/${encodeURIComponent(id)}/suspend`,
        {
          method: "POST",
          body: JSON.stringify({ reason }),
        },
      );
    },
  };
}

export const demoAdminListings: AdminListing[] = [
  {
    id: "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02",
    owner_id: "11111111-1111-4111-8111-111111111111",
    owner_name: "Demo Owner",
    title: "DEMO Covered Bay — Civil Lines",
    description: "Synthetic shaded parking bay near Raipur collectorate.",
    address_private: "Demo Lane 4, Civil Lines, Raipur",
    locality: "Civil Lines, Raipur",
    latitude: 21.2414,
    longitude: 81.6487,
    access_instructions: "Ring the demo gate bell.",
    parking_type: "COVERED",
    length_m: 5.0,
    width_m: 2.5,
    hourly_rate_paise: 3000,
    minimum_minutes: 60,
    time_zone: "Asia/Kolkata",
    authority_declared_at: "2026-12-29T12:00:00Z",
    status: "PENDING",
    is_active: false,
    review_note: null,
    is_demo: true,
    created_at: "2026-12-29T11:30:00Z",
    updated_at: "2026-12-29T12:00:00Z",
    vehicle_types: ["HATCHBACK", "SEDAN"],
    hours: [
      { weekday: 1, opens_at: "09:00", closes_at: "20:00" },
      { weekday: 2, opens_at: "09:00", closes_at: "20:00" },
    ],
    photos: [
      {
        id: "photo-1",
        listing_id: "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02",
        storage_path: "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02/photos/bay-1.jpg",
        display_order: 1,
      },
    ],
    documents: [
      {
        id: "doc-1",
        listing_id: "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02",
        storage_path:
          "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02/documents/demo-authority.pdf",
        document_type: "AUTHORITY",
        review_status: "PENDING",
      },
    ],
  },
];

export function createDemoAdminApi(): AdminApi {
  let rows = demoAdminListings.map((item) => ({ ...item }));
  return {
    async listListings(status?: ListingStatus): Promise<AdminListing[]> {
      return status ? rows.filter((row) => row.status === status) : [...rows];
    },
    async reviewListing(
      id: string,
      decision: "APPROVE" | "REJECT",
      reason: string,
    ): Promise<AdminListing> {
      const trimmed = reason.trim();
      if (!trimmed) {
        throw new Error("Provide a reason for this review decision.");
      }
      rows = rows.map((row) =>
        row.id === id
          ? {
              ...row,
              status: decision === "APPROVE" ? "APPROVED" : "REJECTED",
              is_active: decision === "APPROVE",
              review_note: trimmed,
              updated_at: new Date().toISOString(),
            }
          : row,
      );
      const updated = rows.find((row) => row.id === id);
      if (!updated) throw new Error("Listing not found.");
      return { ...updated };
    },
    async reviewDocument(
      listingId: string,
      documentId: string,
      decision: "ACCEPT" | "REJECT",
    ): Promise<ListingDocument> {
      const nextStatus = decision === "ACCEPT" ? "ACCEPTED" : "REJECTED";
      let updatedDoc: ListingDocument | undefined;
      rows = rows.map((row) => {
        if (row.id !== listingId) return row;
        return {
          ...row,
          documents: row.documents.map((doc) => {
            if (doc.id !== documentId) return doc;
            updatedDoc = { ...doc, review_status: nextStatus };
            return updatedDoc;
          }),
        };
      });
      if (!updatedDoc) throw new Error("Document not found.");
      return updatedDoc;
    },
    async suspendListing(id: string, reason: string): Promise<AdminListing> {
      const trimmed = reason.trim();
      if (!trimmed) {
        throw new Error("Provide a reason for suspension.");
      }
      rows = rows.map((row) =>
        row.id === id
          ? {
              ...row,
              status: "SUSPENDED",
              is_active: false,
              review_note: trimmed,
              updated_at: new Date().toISOString(),
            }
          : row,
      );
      const updated = rows.find((row) => row.id === id);
      if (!updated) throw new Error("Listing not found.");
      return { ...updated };
    },
  };
}
