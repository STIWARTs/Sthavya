import { useEffect, useMemo, useState } from "react";
import {
  AlertCircle,
  CheckCircle2,
  FileText,
  Image,
  MapPin,
  Search,
  ShieldAlert,
  Sparkles,
  X,
} from "lucide-react";
import { motion } from "motion/react";
import type { AdminApi, AdminListing, ListingStatus } from "../types";
import { StatusBadge } from "./StatusBadge";

const statusFilters: Array<{ value: ListingStatus | "ALL"; label: string }> = [
  { value: "ALL", label: "All" },
  { value: "PENDING", label: "Pending" },
  { value: "APPROVED", label: "Approved" },
  { value: "REJECTED", label: "Rejected" },
  { value: "SUSPENDED", label: "Suspended" },
];

const weekdayLabels: Record<number, string> = {
  1: "Mon",
  2: "Tue",
  3: "Wed",
  4: "Thu",
  5: "Fri",
  6: "Sat",
  7: "Sun",
};

export function ReviewQueuePage({ api }: { api: AdminApi }) {
  const [listings, setListings] = useState<AdminListing[]>([]);
  const [statusFilter, setStatusFilter] = useState<ListingStatus | "ALL">(
    "ALL",
  );
  const [query, setQuery] = useState("");
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [reason, setReason] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [submitting, setSubmitting] = useState(false);

  async function refresh(filter: ListingStatus | "ALL") {
    setLoading(true);
    setError(null);
    try {
      const data = await api.listListings(filter === "ALL" ? undefined : filter);
      setListings(data);
      setSelectedId((prev) =>
        prev && data.some((item) => item.id === prev)
          ? prev
          : (data[0]?.id ?? null),
      );
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load queue.");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void refresh(statusFilter);
  }, [statusFilter]);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return listings;
    return listings.filter(
      (item) =>
        (item.title ?? "").toLowerCase().includes(q) ||
        (item.locality ?? "").toLowerCase().includes(q) ||
        (item.owner_name ?? "").toLowerCase().includes(q),
    );
  }, [listings, query]);

  const selected = filtered.find((item) => item.id === selectedId) ?? filtered[0] ?? null;

  async function handleReview(decision: "APPROVE" | "REJECT") {
    if (!selected) return;
    if (!reason.trim()) {
      setError("Enter a review reason before approving or rejecting.");
      return;
    }
    setSubmitting(true);
    setError(null);
    setNotice(null);
    try {
      const updated = await api.reviewListing(selected.id, decision, reason);
      setListings((prev) =>
        prev.map((item) => (item.id === updated.id ? updated : item)),
      );
      setReason("");
      setNotice(
        decision === "APPROVE"
          ? "Listing approved and activated."
          : "Listing rejected and kept inactive.",
      );
    } catch (err) {
      setError(err instanceof Error ? err.message : "Review action failed.");
    } finally {
      setSubmitting(false);
    }
  }

  async function handleSuspend() {
    if (!selected) return;
    if (!reason.trim()) {
      setError("Enter a reason before suspending this listing.");
      return;
    }
    setSubmitting(true);
    setError(null);
    setNotice(null);
    try {
      const updated = await api.suspendListing(selected.id, reason);
      setListings((prev) =>
        prev.map((item) => (item.id === updated.id ? updated : item)),
      );
      setReason("");
      setNotice(
        "Listing suspended. Existing reservations are not cancelled automatically.",
      );
    } catch (err) {
      setError(err instanceof Error ? err.message : "Suspension failed.");
    } finally {
      setSubmitting(false);
    }
  }

  async function handleDocumentReview(
    documentId: string,
    decision: "ACCEPT" | "REJECT",
  ) {
    if (!selected) return;
    setError(null);
    try {
      const updatedDoc = await api.reviewDocument(
        selected.id,
        documentId,
        decision,
      );
      setListings((prev) =>
        prev.map((item) =>
          item.id === selected.id
            ? {
                ...item,
                documents: item.documents.map((d) =>
                  d.id === updatedDoc.id ? updatedDoc : d,
                ),
              }
            : item,
        ),
      );
    } catch (err) {
      setError(err instanceof Error ? err.message : "Document review failed.");
    }
  }

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <h1 className="text-2xl font-bold text-ink">Review queue</h1>
          <p className="text-sm text-ink-secondary">
            Verify listing completeness, photos and owner declarations for DEMO
            submissions.
          </p>
        </div>
        <span className="inline-flex w-fit items-center gap-1.5 rounded-full border border-primary-border bg-primary-soft px-3 py-1 text-xs font-semibold text-primary">
          <Sparkles className="h-3.5 w-3.5" />
          DEMO Review Console
        </span>
      </div>

      {/* Modern Search + Filter Bar */}
      <div className="flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between">
        <div className="relative flex-1 max-w-md">
          <Search className="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-ink-muted" />
          <input
            type="text"
            aria-label="Search review queue"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Search by title, locality, or owner..."
            className="w-full rounded-xl border border-border-strong bg-surface py-2.5 pl-10 pr-9 text-sm text-ink shadow-xs outline-none transition focus:border-primary focus:ring-3 focus:ring-primary/15"
          />
          {query && (
            <button
              type="button"
              aria-label="Clear search"
              onClick={() => setQuery("")}
              className="absolute right-2.5 top-1/2 -translate-y-1/2 rounded-md p-1 text-ink-muted hover:bg-surface-muted hover:text-ink"
            >
              <X className="h-3.5 w-3.5" />
            </button>
          )}
        </div>
        <div className="flex flex-wrap gap-2">
          {statusFilters.map((filter) => {
            const active = statusFilter === filter.value;
            return (
              <button
                key={filter.value}
                type="button"
                onClick={() => setStatusFilter(filter.value)}
                className={`rounded-full border px-3.5 py-1.5 text-xs font-semibold transition ${
                  active
                    ? "border-primary bg-primary text-white shadow-xs"
                    : "border-border-strong bg-surface text-ink-secondary hover:bg-surface-muted"
                }`}
              >
                {filter.label}
              </button>
            );
          })}
        </div>
      </div>

      {error && (
        <div
          role="alert"
          className="flex items-center gap-2 rounded-xl border border-error-border bg-error-soft px-4 py-3 text-sm font-medium text-error"
        >
          <AlertCircle className="h-4 w-4 shrink-0" />
          {error}
        </div>
      )}

      {notice && (
        <div
          role="status"
          className="flex items-center gap-2 rounded-xl border border-success-border bg-success-soft px-4 py-3 text-sm font-medium text-success"
        >
          <CheckCircle2 className="h-4 w-4 shrink-0" />
          {notice}
        </div>
      )}

      <div className="grid gap-6 xl:grid-cols-[minmax(0,1fr)_380px]">
        {/* Left: Queue list */}
        <div className="space-y-4">
          <div className="overflow-hidden rounded-2xl border border-border bg-surface shadow-xs">
            <div className="border-b border-border px-5 py-3 text-xs font-semibold uppercase tracking-wide text-ink-muted">
              Submissions ({filtered.length})
            </div>
            {loading ? (
              <div className="p-6 text-sm text-ink-secondary">
                Loading submissions...
              </div>
            ) : filtered.length === 0 ? (
              <div className="p-8 text-center text-sm text-ink-secondary">
                No listings match the current filter.
              </div>
            ) : (
              <ul className="divide-y divide-border">
                {filtered.map((item) => {
                  const isSelected = selected?.id === item.id;
                  return (
                    <li key={item.id}>
                      <button
                        type="button"
                        onClick={() => {
                          setSelectedId(item.id);
                          setReason("");
                          setError(null);
                          setNotice(null);
                        }}
                        className={`flex w-full items-center justify-between gap-4 px-5 py-4 text-left transition ${
                          isSelected
                            ? "bg-primary-soft/70"
                            : "hover:bg-surface-muted/60"
                        }`}
                      >
                        <div className="min-w-0">
                          <div className="flex flex-wrap items-center gap-2">
                            <span className="truncate font-semibold text-ink">
                              {item.title ?? "Untitled draft"}
                            </span>
                            <StatusBadge status={item.status} />
                          </div>
                          <div className="mt-1 flex items-center gap-3 text-xs text-ink-secondary">
                            <span className="inline-flex items-center gap-1">
                              <MapPin className="h-3.5 w-3.5 text-ink-muted" />
                              {item.locality ?? "No locality"}
                            </span>
                            <span>Owner: {item.owner_name ?? item.owner_id.slice(0, 8)}</span>
                          </div>
                        </div>
                        <span className="tabular-nums shrink-0 text-sm font-semibold text-primary">
                          {item.hourly_rate_paise === null
                            ? "—"
                            : `₹${(item.hourly_rate_paise / 100).toFixed(0)}/hr`}
                        </span>
                      </button>
                    </li>
                  );
                })}
              </ul>
            )}
          </div>

          {selected && (
            <motion.div
              key={selected.id}
              initial={{ opacity: 0, y: 8 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.2 }}
              className="rounded-2xl border border-border bg-surface p-6 shadow-xs space-y-5"
            >
              <div className="flex flex-wrap items-start justify-between gap-3">
                <div>
                  <h2 className="text-lg font-bold text-ink">
                    {selected.title ?? "Untitled draft"}
                  </h2>
                  <p className="mt-1 text-sm text-ink-secondary">
                    {selected.description ?? "No description provided."}
                  </p>
                </div>
                <StatusBadge status={selected.status} />
              </div>

              <div className="grid gap-4 sm:grid-cols-3">
                <InfoCell
                  label="Dimensions"
                  value={
                    selected.length_m && selected.width_m
                      ? `${selected.length_m}m × ${selected.width_m}m`
                      : "Missing"
                  }
                />
                <InfoCell
                  label="Parking type"
                  value={selected.parking_type ?? "Missing"}
                />
                <InfoCell
                  label="Rate (tabular)"
                  value={
                    selected.hourly_rate_paise === null
                      ? "Missing"
                      : `₹${(selected.hourly_rate_paise / 100).toFixed(2)}/hr`
                  }
                />
              </div>

              <div className="grid gap-4 sm:grid-cols-2">
                <InfoCell
                  label="Compatible vehicles"
                  value={selected.vehicle_types.join(", ") || "None"}
                />
                <InfoCell
                  label="Operating hours (Asia/Kolkata)"
                  value={
                    selected.hours
                      .map(
                        (h) =>
                          `${weekdayLabels[h.weekday] ?? h.weekday} ${h.opens_at}–${h.closes_at}`,
                      )
                      .join(", ") || "None"
                  }
                />
              </div>

              <div className="grid gap-4 sm:grid-cols-2">
                <div className="rounded-xl border border-border bg-background p-4">
                  <div className="flex items-center gap-2 text-xs font-semibold uppercase text-ink-muted">
                    <Image className="h-3.5 w-3.5" />
                    Photos ({selected.photos.length}/5)
                  </div>
                  <ul className="mt-2 space-y-1 text-sm text-ink-secondary">
                    {selected.photos.length === 0 ? (
                      <li>No photos attached.</li>
                    ) : (
                      selected.photos.map((photo) => (
                        <li key={photo.id} className="truncate">
                          #{photo.display_order} · {photo.storage_path.split("/").pop()}
                        </li>
                      ))
                    )}
                  </ul>
                </div>

                <div className="rounded-xl border border-border bg-background p-4">
                  <div className="flex items-center gap-2 text-xs font-semibold uppercase text-ink-muted">
                    <FileText className="h-3.5 w-3.5" />
                    Synthetic attachments ({selected.documents.length})
                  </div>
                  <ul className="mt-2 space-y-2 text-sm text-ink-secondary">
                    {selected.documents.length === 0 ? (
                      <li>No optional attachment provided.</li>
                    ) : (
                      selected.documents.map((doc) => (
                        <li
                          key={doc.id}
                          className="flex flex-wrap items-center justify-between gap-2"
                        >
                          <span className="truncate">
                            {doc.document_type} · {doc.review_status}
                          </span>
                          <div className="flex gap-1.5">
                            <button
                              type="button"
                              onClick={() => handleDocumentReview(doc.id, "ACCEPT")}
                              className="rounded-md border border-success-border bg-success-soft px-2 py-0.5 text-xs font-semibold text-success"
                            >
                              Accept
                            </button>
                            <button
                              type="button"
                              onClick={() => handleDocumentReview(doc.id, "REJECT")}
                              className="rounded-md border border-error-border bg-error-soft px-2 py-0.5 text-xs font-semibold text-error"
                            >
                              Reject
                            </button>
                          </div>
                        </li>
                      ))
                    )}
                  </ul>
                </div>
              </div>
            </motion.div>
          )}
        </div>

        {/* Right: Pinned Decision Panel */}
        <aside className="xl:sticky xl:top-6 h-fit rounded-2xl border border-border bg-surface p-6 shadow-xs space-y-4">
          <h2 className="text-base font-bold text-ink">Review decision</h2>
          <p className="text-xs text-ink-secondary">
            Approval checks submission completeness only and does not establish
            property title.
          </p>

          {selected?.review_note && (
            <div className="rounded-xl border border-border bg-surface-muted p-3 text-xs text-ink-secondary">
              <strong className="text-ink">Last note:</strong>{" "}
              {selected.review_note}
            </div>
          )}

          <div>
            <label
              htmlFor="review-reason"
              className="mb-1.5 block text-xs font-semibold text-ink"
            >
              Reason (required)
            </label>
            <textarea
              id="review-reason"
              rows={3}
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              placeholder="Explain approval, rejection, or suspension..."
              className="w-full rounded-xl border border-border-strong bg-surface p-3 text-sm text-ink outline-none transition focus:border-primary focus:ring-3 focus:ring-primary/15"
            />
          </div>

          <div className="flex flex-col gap-2.5">
            <button
              type="button"
              disabled={!selected || submitting || selected.status !== "PENDING"}
              onClick={() => handleReview("APPROVE")}
              className="inline-flex h-11 w-full items-center justify-center gap-2 rounded-xl bg-primary text-sm font-semibold text-white transition hover:bg-primary-pressed disabled:cursor-not-allowed disabled:bg-border disabled:text-ink-muted"
            >
              <CheckCircle2 className="h-4 w-4" />
              Approve
            </button>
            <button
              type="button"
              disabled={!selected || submitting || selected.status !== "PENDING"}
              onClick={() => handleReview("REJECT")}
              className="inline-flex h-11 w-full items-center justify-center gap-2 rounded-xl border border-error-border bg-error-soft text-sm font-semibold text-error transition hover:bg-error-soft/80 disabled:cursor-not-allowed disabled:border-border disabled:bg-surface-muted disabled:text-ink-muted"
            >
              <AlertCircle className="h-4 w-4" />
              Reject
            </button>
            <button
              type="button"
              disabled={
                !selected ||
                submitting ||
                (selected.status !== "APPROVED" &&
                  selected.status !== "PENDING")
              }
              onClick={handleSuspend}
              className="inline-flex h-10 w-full items-center justify-center gap-2 rounded-xl border border-border-strong bg-surface text-sm font-semibold text-ink-secondary transition hover:bg-surface-muted disabled:cursor-not-allowed disabled:opacity-50"
            >
              <ShieldAlert className="h-4 w-4" />
              Suspend listing
            </button>
          </div>
          <p className="text-[11px] leading-relaxed text-ink-muted">
            Suspending a listing hides it from new bookings without cancelling
            existing reservations automatically.
          </p>
        </aside>
      </div>
    </div>
  );
}

function InfoCell({ label, value }: { label: string; value: string }) {
  return (
    <div className="rounded-xl border border-border bg-background p-3.5">
      <div className="text-[11px] font-semibold uppercase tracking-wide text-ink-muted">
        {label}
      </div>
      <div className="mt-1 text-sm font-semibold text-ink tabular-nums">
        {value}
      </div>
    </div>
  );
}
