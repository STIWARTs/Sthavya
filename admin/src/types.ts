export type ListingStatus =
  | "DRAFT"
  | "PENDING"
  | "APPROVED"
  | "REJECTED"
  | "SUSPENDED";

export type BookingStatus =
  | "CONFIRMED"
  | "CHECKED_IN"
  | "OVERTIME"
  | "COMPLETED"
  | "CANCELLED";

export type ReportStatus = "OPEN" | "RESOLVED";

export interface ListingHour {
  weekday: number;
  opens_at: string;
  closes_at: string;
}

export interface ListingPhoto {
  id: string;
  listing_id: string;
  storage_path: string;
  display_order: number;
}

export interface ListingDocument {
  id: string;
  listing_id: string;
  storage_path: string;
  document_type: "AUTHORITY" | "OWNERSHIP" | "OTHER";
  review_status: "PENDING" | "ACCEPTED" | "REJECTED";
}

export interface AdminListing {
  id: string;
  owner_id: string;
  owner_name: string | null;
  title: string | null;
  description: string | null;
  address_private: string | null;
  locality: string | null;
  latitude: number | null;
  longitude: number | null;
  access_instructions: string | null;
  parking_type: "OPEN" | "COVERED" | null;
  length_m: number | null;
  width_m: number | null;
  hourly_rate_paise: number | null;
  minimum_minutes: number;
  time_zone: string;
  authority_declared_at: string | null;
  status: ListingStatus;
  is_active: boolean;
  review_note: string | null;
  is_demo: boolean;
  created_at: string;
  updated_at: string;
  vehicle_types: string[];
  hours: ListingHour[];
  photos: ListingPhoto[];
  documents: ListingDocument[];
}

export interface DemoBooking {
  id: string;
  listing: string;
  vehicle: string;
  plate_number?: string;
  amount_paise: number;
  status: BookingStatus;
}

export interface DemoReport {
  id: string;
  listing_title: string;
  reason: string;
  status: ReportStatus;
  resolution_note?: string;
}

export interface AdminApi {
  listListings(status?: ListingStatus): Promise<AdminListing[]>;
  reviewListing(
    id: string,
    decision: "APPROVE" | "REJECT",
    reason: string,
  ): Promise<AdminListing>;
  reviewDocument(
    listingId: string,
    documentId: string,
    decision: "ACCEPT" | "REJECT",
  ): Promise<ListingDocument>;
  suspendListing(id: string, reason: string): Promise<AdminListing>;
}
