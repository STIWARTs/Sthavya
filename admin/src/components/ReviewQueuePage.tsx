import { useEffect, useMemo, useState } from "react";
import {
  AlertCircle,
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
    <div className="flex h-full flex-1 flex-col gap-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="font-heading text-2xl font-bold text-ink">
            Review queue
          </h1>
          <p className="text-sm text-ink-secondary">
            {filtered.length} DEMO submission{filtered.length === 1 ? "" : "s"}
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-1.5 rounded-full border border-border-strong bg-white/60 p-1">
          {statusTabs.map((tab) => {
            const selectedTab = statusFilter === tab.value;
            return (
              <button
                key={tab.value}
                type="button"
                onClick={() => setStatusFilter(tab.value)}
                className={`rounded-full px-3.5 py-1.5 text-xs font-semibold transition ${
                  selectedTab
                    ? "bg-ink text-white shadow-xs"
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
          className="flex items-center gap-2 rounded-2xl border border-error-border bg-error-soft px-4 py-3 text-sm font-medium text-error"
        >
          <AlertCircle className="h-4 w-4 shrink-0" />
          {error}
        </div>
      )}

      {notice && (
        <div
          role="status"
          className="flex items-center gap-2 rounded-2xl border border-success-border bg-success-soft px-4 py-3 text-sm font-medium text-success"
        >
          <CheckCircle2 className="h-4 w-4 shrink-0" />
          {notice}
        </div>
      )}

      {loading ? (
        <div className="spatial-tile rounded-[24px] p-10 text-center text-sm text-ink-secondary">
          Loading submissions...
        </div>
      ) : filtered.length === 0 ? (
        <div className="spatial-tile rounded-[24px] p-10 text-center text-sm text-ink-secondary">
          No listings match this filter.
        </div>
      ) : (
        <div className="grid flex-1 gap-6 lg:grid-cols-[minmax(0,1.35fr)_minmax(360px,0.85fr)]">
          {/* Left Bento Column */}
          <div className="flex flex-col gap-6 min-w-0">
            {/* Hero Listing Preview Tile */}
            {selected && (
              <motion.section
                key={selected.id}
                initial={{ opacity: 0, y: 8 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ duration: 0.2 }}
                className="spatial-tile relative flex flex-1 flex-col justify-between overflow-hidden rounded-[28px] p-7 sm:p-8"
              >
                <div className="flex items-start justify-between gap-3">
                  <StatusBadge status={selected.status} />
                  <span className="rounded-full border border-border-strong bg-white/80 px-3.5 py-1 text-xs font-semibold text-ink-secondary">
                    DEMO · {selected.parking_type ?? "UNSPECIFIED"}
                  </span>
                </div>

                {/* Crisp minimalist parking bay graphic band */}
                <div className="my-6 flex items-center justify-center rounded-2xl border border-primary-border/60 bg-gradient-to-br from-primary-soft via-white/80 to-sky-50 py-10">
                  <svg
                    viewBox="0 0 280 110"
                    className="h-28 w-auto"
                    fill="none"
                    aria-hidden="true"
                  >
                    <rect
                      x="24"
                      y="24"
                      width="232"
                      height="68"
                      rx="16"
                      fill="#EFF4FF"
                      stroke="#B2CCFF"
                      strokeWidth="2"
                    />
                    <line
                      x1="88"
                      y1="36"
                      x2="88"
                      y2="80"
                      stroke="#93C5FD"
                      strokeWidth="3"
                      strokeDasharray="6 5"
                      strokeLinecap="round"
                    />
                    <line
                      x1="192"
                      y1="36"
                      x2="192"
                      y2="80"
                      stroke="#93C5FD"
                      strokeWidth="3"
                      strokeDasharray="6 5"
                      strokeLinecap="round"
                    />
                    <rect
                      x="108"
                      y="44"
                      width="64"
                      height="32"
                      rx="10"
                      fill="#FFFFFF"
                      stroke="#175CD3"
                      strokeWidth="2.5"
                    />
                    <path
                      d="M118 44L124 32H156L162 44"
                      stroke="#175CD3"
                      strokeWidth="2.5"
                      strokeLinejoin="round"
                      fill="#DBEAFE"
                    />
                    <circle cx="122" cy="76" r="5" fill="#0F172A" />
                    <circle cx="158" cy="76" r="5" fill="#0F172A" />
                  </svg>
                </div>

                <div className="flex flex-wrap items-end justify-between gap-6">
                  <div className="min-w-0">
                    <h2 className="font-heading text-3xl font-bold text-ink">
                      {selected.title ?? "Untitled draft"}
                    </h2>
                    <p className="mt-2 max-w-xl text-sm text-ink-secondary">
                      {selected.description ?? "No description provided."}
                    </p>
                    <div className="mt-3 flex items-center gap-1.5 text-sm font-medium text-ink-secondary">
                      <MapPin className="h-4 w-4 text-ink-muted" />
                      <span>{selected.locality ?? "No locality"}</span>
                    </div>
                  </div>
                  <div className="text-right">
                    <div className="font-heading text-5xl font-bold text-ink tabular-nums">
                      {selected.hourly_rate_paise === null
                        ? "—"
                        : `₹${(selected.hourly_rate_paise / 100).toFixed(0)}`}
                    </div>
                    <div className="mt-1 text-sm font-medium text-ink-muted">
                      per hour
                    </div>
                  </div>
                </div>
              </motion.section>
            )}

            {/* Compact Bento Details Row */}
            {selected && (
              <div className="grid gap-6 sm:grid-cols-2">
                <div className="spatial-tile rounded-[26px] p-7">
                  <div className="text-xs font-semibold uppercase tracking-wide text-ink-muted">
                    Dimensions & fit
                  </div>
                  <div className="mt-3 font-heading text-2xl font-bold text-ink tabular-nums">
                    {selected.length_m && selected.width_m
                      ? `${selected.length_m}m × ${selected.width_m}m`
                      : "Missing"}
                  </div>
                  <div className="mt-3 flex flex-wrap gap-2">
                    {selected.vehicle_types.map((type) => (
                      <span
                        key={type}
                        className="rounded-full border border-border-strong bg-white px-3 py-1 text-xs font-semibold text-ink-secondary"
                      >
                        {type}
                      </span>
                    ))}
                  </div>
                </div>

                <div className="spatial-tile rounded-[26px] p-7">
                  <div className="text-xs font-semibold uppercase tracking-wide text-ink-muted">
                    Operating hours
                  </div>
                  <div className="mt-3 text-base font-semibold leading-relaxed text-ink tabular-nums">
                    {selected.hours
                      .map(
                        (h) =>
                          `${weekdayLabels[h.weekday] ?? h.weekday} ${h.opens_at}–${h.closes_at}`,
                      )
                      .join(" · ") || "None"}
                  </div>
                  <div className="mt-2 text-xs font-medium text-ink-muted">
                    {selected.time_zone}
                  </div>
                </div>
              </div>
            )}

            {/* Media + Queue Switcher Row */}
            {selected && (
              <div className="grid gap-6 sm:grid-cols-2">
                <div className="spatial-tile rounded-[26px] p-7">
                  <div className="flex items-center gap-2 text-xs font-semibold uppercase tracking-wide text-ink-muted">
                    <Image className="h-4 w-4" />
                    Photos ({selected.photos.length}/5)
                  </div>
                  <ul className="mt-3 space-y-1.5 text-sm font-medium text-ink-secondary">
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

                <div className="spatial-tile rounded-[26px] p-7">
                  <div className="flex items-center gap-2 text-xs font-semibold uppercase tracking-wide text-ink-muted">
                    <FileText className="h-4 w-4" />
                    Attachment ({selected.documents.length})
                  </div>
                  <ul className="mt-3 space-y-2.5 text-sm text-ink-secondary">
                    {selected.documents.length === 0 ? (
                      <li>None attached.</li>
                    ) : (
                      selected.documents.map((doc) => (
                        <li
                          key={doc.id}
                          className="flex flex-wrap items-center justify-between gap-2"
                        >
                          <span className="text-xs font-semibold text-ink">
                            {doc.document_type} · {doc.review_status}
                          </span>
                          <div className="flex gap-2">
                            <button
                              type="button"
                              onClick={() =>
                                handleDocumentReview(doc.id, "ACCEPT")
                              }
                              className="rounded-full bg-success-soft px-3 py-1 text-xs font-semibold text-success"
                            >
                              Accept
                            </button>
                            <button
                              type="button"
                              onClick={() =>
                                handleDocumentReview(doc.id, "REJECT")
                              }
                              className="rounded-full bg-error-soft px-3 py-1 text-xs font-semibold text-error"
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
              <div className="spatial-tile flex flex-wrap gap-2 rounded-[22px] p-3">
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
                      className={`rounded-full px-3.5 py-1.5 text-xs font-semibold transition ${
                        isSelected
                          ? "bg-ink text-white"
                          : "bg-white/70 text-ink-secondary hover:bg-white"
                      }`}
                    >
                      {item.title ?? "Untitled draft"}
                    </button>
                  );
                })}
              </div>
            )}
          </div>

          {/* Right Bento Column: Decision Panel */}
          <aside className="spatial-tile flex h-full flex-col justify-between rounded-[28px] p-8 space-y-6">
            <div className="space-y-5">
              <div className="flex items-center justify-between gap-2">
                <h2 className="font-heading text-2xl font-bold text-ink">
                  Review decision
                </h2>
                <span className="rounded-full border border-border-strong bg-white px-3 py-1 text-xs font-semibold text-ink-secondary">
                  {selected?.owner_name ?? "—"}
                </span>
              </div>

              <p className="text-sm leading-relaxed text-ink-secondary">
                Approval verifies completeness only and does not establish
                property title.
              </p>

              {selected?.review_note && (
                <div className="rounded-2xl bg-white/75 p-4 text-sm text-ink-secondary">
                  <strong className="text-ink">Last note:</strong>{" "}
                  {selected.review_note}
                </div>
              )}

              <div>
                <label
                  htmlFor="review-reason"
                  className="mb-2 block text-xs font-semibold uppercase tracking-wide text-ink-muted"
                >
                  Reason (required)
                </label>
                <textarea
                  id="review-reason"
                  rows={6}
                  value={reason}
                  onChange={(e) => setReason(e.target.value)}
                  placeholder="Write a clear reason for this decision..."
                  className="w-full resize-none rounded-2xl border border-border-strong bg-white/90 p-4 text-sm text-ink outline-none transition placeholder:text-ink-muted focus:border-primary focus:bg-white focus:ring-3 focus:ring-primary/15"
                />
              </div>
            </div>

            <div className="flex flex-col gap-3 pt-2">
              <button
                type="button"
                disabled={
                  !selected || submitting || selected.status !== "PENDING"
                }
                onClick={() => handleReview("APPROVE")}
                className="inline-flex h-13 w-full items-center justify-center gap-2 rounded-full bg-primary text-base font-semibold text-white shadow-sm transition hover:bg-primary-pressed disabled:cursor-not-allowed disabled:bg-ink/15 disabled:text-ink-muted"
              >
                <CheckCircle2 className="h-5 w-5" />
                Approve
              </button>
              <div className="grid grid-cols-2 gap-3">
                <button
                  type="button"
                  disabled={
                    !selected || submitting || selected.status !== "PENDING"
                  }
                  onClick={() => handleReview("REJECT")}
                  className="inline-flex h-12 items-center justify-center gap-1.5 rounded-full border border-error-border bg-error-soft text-sm font-semibold text-error transition hover:bg-error-border/50 disabled:cursor-not-allowed disabled:border-border disabled:bg-ink/10 disabled:text-ink-muted"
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
                  className="inline-flex h-12 items-center justify-center gap-1.5 rounded-full border border-border-strong bg-white text-sm font-semibold text-ink transition hover:bg-surface-muted disabled:cursor-not-allowed disabled:opacity-50"
                >
                  <ShieldAlert className="h-4 w-4" />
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
