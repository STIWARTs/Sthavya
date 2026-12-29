import { useEffect, useMemo, useState } from "react";
import {
  AlertCircle,
  CarFront,
  CheckCircle2,
  FileText,
  Image,
  MapPin,
  ShieldAlert,
} from "lucide-react";
import { motion } from "motion/react";
import type { AdminApi, AdminListing, ListingStatus } from "../types";
import { StatusBadge } from "./StatusBadge";

const weekdayLabels: Record<number, string> = {
  1: "Mon",
  2: "Tue",
  3: "Wed",
  4: "Thu",
  5: "Fri",
  6: "Sat",
  7: "Sun",
};

const statusTabs: Array<{ value: ListingStatus | "ALL"; label: string }> = [
  { value: "ALL", label: "All" },
  { value: "PENDING", label: "Pending" },
  { value: "APPROVED", label: "Approved" },
  { value: "REJECTED", label: "Rejected" },
  { value: "SUSPENDED", label: "Suspended" },
];

export function ReviewQueuePage({
  api,
  externalQuery = "",
}: {
  api: AdminApi;
  externalQuery?: string;
}) {
  const [listings, setListings] = useState<AdminListing[]>([]);
  const [statusFilter, setStatusFilter] = useState<ListingStatus | "ALL">(
    "ALL",
  );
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
      const data = await api.listListings(
        filter === "ALL" ? undefined : filter,
      );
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

  const effectiveQuery = externalQuery.trim().toLowerCase();

  const filtered = useMemo(() => {
    if (!effectiveQuery) return listings;
    return listings.filter(
      (item) =>
        (item.title ?? "").toLowerCase().includes(effectiveQuery) ||
        (item.locality ?? "").toLowerCase().includes(effectiveQuery) ||
        (item.owner_name ?? "").toLowerCase().includes(effectiveQuery),
    );
  }, [listings, effectiveQuery]);

  const selected =
    filtered.find((item) => item.id === selectedId) ?? filtered[0] ?? null;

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
    <div className="mx-auto w-full max-w-5xl space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="font-heading text-xl font-bold text-ink">
            Review queue
          </h1>
          <p className="text-xs text-ink-secondary">
            {filtered.length} DEMO submission{filtered.length === 1 ? "" : "s"}
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-1 rounded-full border border-border bg-surface-muted/60 p-1">
          {statusTabs.map((tab) => {
            const selectedTab = statusFilter === tab.value;
            return (
              <button
                key={tab.value}
                type="button"
                onClick={() => setStatusFilter(tab.value)}
                className={`rounded-full px-3 py-1 text-xs font-semibold transition ${
                  selectedTab
                    ? "bg-ink text-white"
                    : "text-ink-secondary hover:bg-white hover:text-ink"
                }`}
              >
                {tab.label}
              </button>
            );
          })}
        </div>
      </div>

      {error && (
        <div
          role="alert"
          className="flex items-center gap-2 rounded-xl border border-error-border bg-error-soft px-4 py-2.5 text-sm font-medium text-error"
        >
          <AlertCircle className="h-4 w-4 shrink-0" />
          {error}
        </div>
      )}

      {notice && (
        <div
          role="status"
          className="flex items-center gap-2 rounded-xl border border-success-border bg-success-soft px-4 py-2.5 text-sm font-medium text-success"
        >
          <CheckCircle2 className="h-4 w-4 shrink-0" />
          {notice}
        </div>
      )}

      {loading ? (
        <div className="rounded-xl border border-border bg-white p-8 text-center text-sm text-ink-secondary">
          Loading submissions...
        </div>
      ) : filtered.length === 0 ? (
        <div className="rounded-xl border border-border bg-white p-8 text-center text-sm text-ink-secondary">
          No listings match this filter.
        </div>
      ) : (
        <div className="grid items-start gap-5 lg:grid-cols-[minmax(0,1fr)_340px]">
          {/* Left Column */}
          <div className="min-w-0 space-y-4">
            {/* Compact Listing Summary Card */}
            {selected && (
              <motion.section
                key={selected.id}
                initial={{ opacity: 0, y: 6 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ duration: 0.18 }}
                className="rounded-xl border border-border bg-white p-5 space-y-4"
              >
                <div className="flex items-center justify-between gap-3">
                  <StatusBadge status={selected.status} />
                  <span className="rounded-full border border-border bg-surface-muted/60 px-2.5 py-0.5 text-[11px] font-semibold text-ink-secondary">
                    DEMO · {selected.parking_type ?? "UNSPECIFIED"}
                  </span>
                </div>

                <div className="flex flex-wrap items-start gap-4">
                  {/* Clean uniform-stroke icon */}
                  <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-xl border border-border bg-surface-muted/70 text-ink-secondary">
                    <CarFront className="h-5 w-5" strokeWidth={1.75} />
                  </div>

                  <div className="min-w-0 flex-1">
                    <h2 className="font-sans text-lg font-semibold tracking-tight text-ink">
                      {selected.title ?? "Untitled draft"}
                    </h2>
                    <p className="mt-1 text-sm text-ink-secondary">
                      {selected.description ?? "No description provided."}
                    </p>
                    <div className="mt-2 flex items-center gap-1.5 text-xs font-medium text-ink-secondary">
                      <MapPin className="h-3.5 w-3.5 text-ink-muted" />
                      <span>{selected.locality ?? "No locality"}</span>
                    </div>
                  </div>

                  <div className="shrink-0 text-right">
                    <div className="font-heading text-2xl font-bold text-ink tabular-nums">
                      {selected.hourly_rate_paise === null
                        ? "—"
                        : `₹${(selected.hourly_rate_paise / 100).toFixed(0)}`}
                    </div>
                    <div className="text-xs font-medium text-ink-muted">
                      per hour
                    </div>
                  </div>
                </div>
              </motion.section>
            )}

            {/* Compact Details Row */}
            {selected && (
              <div className="grid gap-4 sm:grid-cols-2">
                <div className="rounded-xl border border-border bg-white p-4">
                  <div className="text-[11px] font-semibold uppercase tracking-wide text-ink-muted">
                    Dimensions & fit
                  </div>
                  <div className="mt-1.5 font-sans text-base font-semibold text-ink tabular-nums">
                    {selected.length_m && selected.width_m
                      ? `${selected.length_m}m × ${selected.width_m}m`
                      : "Missing"}
                  </div>
                  <div className="mt-2 flex flex-wrap gap-1.5">
                    {selected.vehicle_types.map((type) => (
                      <span
                        key={type}
                        className="rounded-full border border-border bg-surface-muted/50 px-2.5 py-0.5 text-[11px] font-semibold text-ink-secondary"
                      >
                        {type}
                      </span>
                    ))}
                  </div>
                </div>

                <div className="rounded-xl border border-border bg-white p-4">
                  <div className="text-[11px] font-semibold uppercase tracking-wide text-ink-muted">
                    Operating hours
                  </div>
                  <div className="mt-1.5 text-sm font-semibold leading-snug text-ink tabular-nums">
                    {selected.hours
                      .map(
                        (h) =>
                          `${weekdayLabels[h.weekday] ?? h.weekday} ${h.opens_at}–${h.closes_at}`,
                      )
                      .join(" · ") || "None"}
                  </div>
                  <div className="mt-1 text-xs text-ink-muted">
                    {selected.time_zone}
                  </div>
                </div>
              </div>
            )}

            {/* Media Row */}
            {selected && (
              <div className="grid gap-4 sm:grid-cols-2">
                <div className="rounded-xl border border-border bg-white p-4">
                  <div className="flex items-center gap-1.5 text-[11px] font-semibold uppercase tracking-wide text-ink-muted">
                    <Image className="h-3.5 w-3.5" />
                    Photos ({selected.photos.length}/5)
                  </div>
                  <ul className="mt-2 space-y-1 text-xs font-medium text-ink-secondary">
                    {selected.photos.length === 0 ? (
                      <li>No photos attached.</li>
                    ) : (
                      selected.photos.map((photo) => (
                        <li key={photo.id} className="truncate">
                          #{photo.display_order} ·{" "}
                          {photo.storage_path.split("/").pop()}
                        </li>
                      ))
                    )}
                  </ul>
                </div>

                <div className="rounded-xl border border-border bg-white p-4">
                  <div className="flex items-center gap-1.5 text-[11px] font-semibold uppercase tracking-wide text-ink-muted">
                    <FileText className="h-3.5 w-3.5" />
                    Attachment ({selected.documents.length})
                  </div>
                  <ul className="mt-2 space-y-2 text-xs text-ink-secondary">
                    {selected.documents.length === 0 ? (
                      <li>None attached.</li>
                    ) : (
                      selected.documents.map((doc) => (
                        <li
                          key={doc.id}
                          className="flex flex-wrap items-center justify-between gap-2"
                        >
                          <span className="font-semibold text-ink">
                            {doc.document_type} · {doc.review_status}
                          </span>
                          <div className="flex gap-1.5">
                            <button
                              type="button"
                              onClick={() =>
                                handleDocumentReview(doc.id, "ACCEPT")
                              }
                              className="rounded-full bg-success-soft px-2.5 py-0.5 text-[11px] font-semibold text-success"
                            >
                              Accept
                            </button>
                            <button
                              type="button"
                              onClick={() =>
                                handleDocumentReview(doc.id, "REJECT")
                              }
                              className="rounded-full bg-error-soft px-2.5 py-0.5 text-[11px] font-semibold text-error"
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
            )}

            {/* Queue list strip when there are multiple submissions */}
            {filtered.length > 1 && (
              <div className="flex flex-wrap gap-2 rounded-xl border border-border bg-white p-2.5">
                {filtered.map((item) => {
                  const isSelected = selected?.id === item.id;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => {
                        setSelectedId(item.id);
                        setReason("");
                        setError(null);
                        setNotice(null);
                      }}
                      className={`rounded-full px-3 py-1 text-xs font-semibold transition ${
                        isSelected
                          ? "bg-ink text-white"
                          : "bg-surface-muted text-ink-secondary hover:text-ink"
                      }`}
                    >
                      {item.title ?? "Untitled draft"}
                    </button>
                  );
                })}
              </div>
            )}
          </div>

          {/* Right Column: Compact Decision Panel */}
          <aside className="rounded-xl border border-border bg-white p-5 space-y-4 lg:sticky lg:top-6">
            <div className="flex items-center justify-between gap-2">
              <h2 className="font-sans text-base font-semibold tracking-tight text-ink">
                Review decision
              </h2>
              <span className="rounded-full border border-border bg-surface-muted/60 px-2.5 py-0.5 text-[11px] font-semibold text-ink-secondary">
                {selected?.owner_name ?? "—"}
              </span>
            </div>

            <p className="text-xs leading-relaxed text-ink-secondary">
              Approval verifies completeness only and does not establish
              property title.
            </p>

            {selected?.review_note && (
              <div className="rounded-lg bg-surface-muted p-3 text-xs text-ink-secondary">
                <strong className="text-ink">Last note:</strong>{" "}
                {selected.review_note}
              </div>
            )}

            <div>
              <label
                htmlFor="review-reason"
                className="mb-1.5 block text-[11px] font-semibold uppercase tracking-wide text-ink-muted"
              >
                Reason (required)
              </label>
              <textarea
                id="review-reason"
                rows={3}
                value={reason}
                onChange={(e) => setReason(e.target.value)}
                placeholder="Write a clear reason for this decision..."
                className="w-full resize-none rounded-lg border border-border bg-white p-3 text-sm text-ink outline-none transition placeholder:text-ink-muted focus:border-primary focus:ring-2 focus:ring-primary/15"
              />
            </div>

            <div className="flex flex-col gap-2 pt-1">
              <button
                type="button"
                disabled={
                  !selected || submitting || selected.status !== "PENDING"
                }
                onClick={() => handleReview("APPROVE")}
                className="inline-flex h-10 w-full items-center justify-center gap-1.5 rounded-lg bg-primary text-sm font-semibold text-white transition hover:bg-primary-pressed disabled:cursor-not-allowed disabled:bg-ink/10 disabled:text-ink-muted"
              >
                <CheckCircle2 className="h-4 w-4" />
                Approve
              </button>
              <div className="grid grid-cols-2 gap-2">
                <button
                  type="button"
                  disabled={
                    !selected || submitting || selected.status !== "PENDING"
                  }
                  onClick={() => handleReview("REJECT")}
                  className="inline-flex h-9 items-center justify-center gap-1.5 rounded-lg border border-error-border bg-error-soft text-xs font-semibold text-error transition hover:bg-error-border/50 disabled:cursor-not-allowed disabled:border-border disabled:bg-ink/5 disabled:text-ink-muted"
                >
                  <AlertCircle className="h-3.5 w-3.5" />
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
                  className="inline-flex h-9 items-center justify-center gap-1.5 rounded-lg border border-border bg-white text-xs font-semibold text-ink transition hover:bg-surface-muted disabled:cursor-not-allowed disabled:opacity-50"
                >
                  <ShieldAlert className="h-3.5 w-3.5" />
                  Suspend listing
                </button>
              </div>
            </div>
          </aside>
        </div>
      )}
    </div>
  );
}
