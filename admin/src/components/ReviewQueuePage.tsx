import { useEffect, useMemo, useState } from "react";
import {
  CheckCircle2,
  ExternalLink,
  Eye,
  FileText,
  Image as ImageIcon,
  MapPin,
  X,
} from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { supabaseClient } from "../supabaseClient";
import type {
  AdminApi,
  AdminListing,
  ListingDocument,
  ListingPhoto,
  ListingStatus,
} from "../types";
import {
  formatDocumentType,
  formatDocReviewStatus,
  formatMoney,
  formatParkingType,
  formatWaitDuration,
} from "../utils/format";
import { BayPlan } from "./BayPlan";
import { EmptyState } from "./EmptyState";
import {
  ConfirmDialog,
  ErrorState,
  GlobalSearchInput,
  LoadingSkeleton,
} from "./FeedbackStates";
import { MapPinCard } from "./MapPinCard";
import { StatusBadge } from "./StatusBadge";
import { WeeklyHours } from "./WeeklyHours";

const statusTabs: Array<{ value: ListingStatus | "ALL"; label: string }> = [
  { value: "ALL", label: "All" },
  { value: "PENDING", label: "Pending" },
  { value: "APPROVED", label: "Approved" },
  { value: "REJECTED", label: "Rejected" },
  { value: "SUSPENDED", label: "Suspended" },
];

const CHECKLIST_ITEMS = [
  { id: "doc", label: "Authority document accepted" },
  { id: "photos", label: "Photos match the described space" },
  {
    id: "pin",
    label: "Pin is on private land, not a road, footpath or municipal land",
  },
  { id: "fit", label: "Space fits the listed vehicles" },
  { id: "price", label: "Price and hours are set" },
] as const;

const REASON_CHIPS = [
  "Photos unclear",
  "Document missing",
  "Pin is on public road",
];

const signedUrlCache = new Map<string, string>();

function cleanFileName(storagePath: string): string {
  const base = storagePath.split("/").pop() ?? "file";
  const stripped = base.replace(/^\d{10,}-/, "");
  return stripped || base;
}

function isImagePath(storagePath: string): boolean {
  const lower = storagePath.toLowerCase();
  return (
    lower.endsWith(".jpg") ||
    lower.endsWith(".jpeg") ||
    lower.endsWith(".png") ||
    lower.endsWith(".webp")
  );
}

function useSignedMediaUrl(storagePath: string | null): {
  url: string | null;
  loading: boolean;
} {
  const [url, setUrl] = useState<string | null>(() => {
    if (!storagePath) return null;
    if (/^https?:\/\//i.test(storagePath)) return storagePath;
    return signedUrlCache.get(storagePath) ?? null;
  });
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (!storagePath) {
      setUrl(null);
      setLoading(false);
      return;
    }
    if (/^https?:\/\//i.test(storagePath)) {
      setUrl(storagePath);
      setLoading(false);
      return;
    }
    const cached = signedUrlCache.get(storagePath);
    if (cached) {
      setUrl(cached);
      setLoading(false);
      return;
    }
    if (!supabaseClient) {
      setUrl(null);
      setLoading(false);
      return;
    }
    let cancelled = false;
    setLoading(true);
    void supabaseClient.storage
      .from("listing-media")
      .createSignedUrl(storagePath, 3600)
      .then(({ data, error }) => {
        if (cancelled) return;
        if (!error && data?.signedUrl) {
          signedUrlCache.set(storagePath, data.signedUrl);
          setUrl(data.signedUrl);
        } else {
          setUrl(null);
        }
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [storagePath]);

  return { url, loading };
}

function SubmissionThumb({ photo }: { photo: ListingPhoto | undefined }) {
  const [failed, setFailed] = useState(false);
  const { url } = useSignedMediaUrl(photo?.storage_path ?? null);

  return (
    <div className="mt-0.5 flex h-9 w-12 shrink-0 items-center justify-center overflow-hidden rounded-[6px] border border-line bg-ground text-ink-500">
      {url && !failed ? (
        <img
          src={url}
          alt=""
          onError={() => setFailed(true)}
          className="h-full w-full object-cover"
        />
      ) : (
        <ImageIcon className="h-4 w-4" strokeWidth={1.75} />
      )}
    </div>
  );
}

function PhotoThumbnail({
  photo,
  onClick,
}: {
  photo: ListingPhoto;
  onClick: () => void;
}) {
  const [imgFailed, setImgFailed] = useState(false);
  const { url, loading } = useSignedMediaUrl(photo.storage_path);
  const fileName = cleanFileName(photo.storage_path);

  return (
    <button
      type="button"
      onClick={onClick}
      aria-label={`View photo ${photo.display_order}: ${fileName}`}
      className="group relative aspect-[16/10] w-full overflow-hidden rounded-[8px] border border-line bg-ground text-left"
    >
      {url && !imgFailed ? (
        <img
          src={url}
          alt={`Parking bay view ${photo.display_order}`}
          onError={() => setImgFailed(true)}
          className="h-full w-full object-cover"
        />
      ) : (
        <div className="flex h-full w-full flex-col items-center justify-center gap-1.5 bg-ground px-3 text-center text-ink-500">
          <ImageIcon className="h-6 w-6" strokeWidth={1.75} />
          <span className="max-w-full truncate text-xs font-medium text-ink-700">
            {loading ? "Loading photo..." : fileName}
          </span>
        </div>
      )}
      <span className="absolute right-2 bottom-2 inline-flex items-center gap-1 rounded-[6px] bg-ink-900/75 px-2 py-0.5 text-[11px] font-medium text-surface opacity-0 transition group-hover:opacity-100 group-focus-visible:opacity-100">
        <Eye className="h-3 w-3" strokeWidth={1.75} />
        View
      </span>
    </button>
  );
}

function PhotoLightboxBody({ photo }: { photo: ListingPhoto }) {
  const { url, loading } = useSignedMediaUrl(photo.storage_path);
  const [imgFailed, setImgFailed] = useState(false);
  const fileName = cleanFileName(photo.storage_path);

  if (loading) {
    return (
      <div className="flex aspect-[16/10] w-full items-center justify-center bg-ground p-6 text-sm text-ink-500">
        Loading photo...
      </div>
    );
  }
  if (url && !imgFailed) {
    return (
      <div className="flex max-h-[75vh] w-full flex-col items-center justify-center bg-ground">
        <img
          src={url}
          alt={fileName}
          onError={() => setImgFailed(true)}
          className="max-h-[68vh] w-full object-contain"
        />
        <div className="flex w-full items-center justify-between border-t border-line bg-surface px-4 py-2.5 text-xs text-ink-700">
          <span className="truncate font-medium">{fileName}</span>
          <a
            href={url}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex shrink-0 items-center gap-1 font-medium text-blue-600 hover:underline"
          >
            <ExternalLink className="h-3.5 w-3.5" strokeWidth={1.75} />
            Open full size
          </a>
        </div>
      </div>
    );
  }
  return (
    <div className="flex aspect-[16/10] w-full items-center justify-center bg-ground p-6">
      <div className="text-center text-ink-700">
        <ImageIcon
          className="mx-auto mb-2 h-10 w-10 text-ink-500"
          strokeWidth={1.75}
        />
        <p className="text-sm font-medium text-ink-900">{fileName}</p>
        <p className="mt-1 text-xs text-ink-500">
          Preview unavailable in offline mode.
        </p>
      </div>
    </div>
  );
}

function DocumentViewerBody({ doc }: { doc: ListingDocument }) {
  const { url, loading } = useSignedMediaUrl(doc.storage_path);
  const fileName = cleanFileName(doc.storage_path);
  const isImage = isImagePath(doc.storage_path);

  if (loading) {
    return (
      <div className="flex min-h-[360px] items-center justify-center bg-ground p-8 text-sm text-ink-500">
        Loading document...
      </div>
    );
  }
  if (url) {
    return (
      <div className="flex flex-col bg-ground">
        {isImage ? (
          <img
            src={url}
            alt={fileName}
            className="max-h-[65vh] w-full object-contain p-4"
          />
        ) : (
          <iframe
            src={url}
            title={fileName}
            className="h-[65vh] w-full border-0 bg-white"
          />
        )}
        <div className="flex items-center justify-between border-t border-line bg-surface px-5 py-2.5 text-xs text-ink-700">
          <span className="truncate font-medium">
            {fileName} · {formatDocReviewStatus(doc.review_status)}
          </span>
          <a
            href={url}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex shrink-0 items-center gap-1 font-medium text-blue-600 hover:underline"
          >
            <ExternalLink className="h-3.5 w-3.5" strokeWidth={1.75} />
            Open in new tab
          </a>
        </div>
      </div>
    );
  }
  return (
    <div className="flex min-h-[280px] flex-col items-center justify-center bg-ground p-8 text-center">
      <FileText
        className="mb-3 h-10 w-10 text-blue-600"
        strokeWidth={1.75}
      />
      <p className="text-sm font-medium text-ink-900">{fileName}</p>
      <p className="mt-1 text-xs text-ink-500">
        Status: {formatDocReviewStatus(doc.review_status)}
      </p>
    </div>
  );
}

export function ReviewQueuePage({
  api,
  listings: externalListings,
  onListingsChange,
  externalQuery = "",
  onExternalQueryChange,
  initialFilter = "ALL",
  initialSelectedId = null,
  onNotify,
}: {
  api: AdminApi;
  listings?: AdminListing[];
  onListingsChange?: (rows: AdminListing[]) => void;
  externalQuery?: string;
  onExternalQueryChange?: (q: string) => void;
  initialFilter?: ListingStatus | "ALL";
  initialSelectedId?: string | null;
  onNotify?: (message: string) => void;
}) {
  const [localListings, setLocalListings] = useState<AdminListing[]>(
    externalListings ?? [],
  );
  const [statusFilter, setStatusFilter] = useState<ListingStatus | "ALL">(
    initialFilter,
  );
  const [selectedId, setSelectedId] = useState<string | null>(
    initialSelectedId,
  );
  const [localQuery, setLocalQuery] = useState(externalQuery);
  const [reason, setReason] = useState("");
  const [reasonError, setReasonError] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(!externalListings);
  const [submitting, setSubmitting] = useState(false);

  const [checks, setChecks] = useState<Record<string, boolean>>({});
  const [viewedDocIds, setViewedDocIds] = useState<Record<string, boolean>>({});
  const [activePhoto, setActivePhoto] = useState<ListingPhoto | null>(null);
  const [activeDoc, setActiveDoc] = useState<ListingDocument | null>(null);
  const [confirmAction, setConfirmAction] = useState<
    "REJECT" | "SUSPEND" | null
  >(null);

  const listings = externalListings ?? localListings;

  function updateListings(updater: (prev: AdminListing[]) => AdminListing[]) {
    if (onListingsChange) {
      onListingsChange(updater(listings));
    } else {
      setLocalListings(updater);
    }
  }

  async function refresh() {
    setLoading(true);
    setError(null);
    try {
      const data = await api.listListings();
      if (onListingsChange) {
        onListingsChange(data);
      } else {
        setLocalListings(data);
      }
      setSelectedId((prev) =>
        prev && data.some((item) => item.id === prev)
          ? prev
          : (data.find((item) => item.status !== "DRAFT")?.id ?? null),
      );
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load queue.");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    if (!externalListings) {
      void refresh();
    } else {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    setStatusFilter(initialFilter);
  }, [initialFilter]);

  useEffect(() => {
    if (initialSelectedId) {
      setSelectedId(initialSelectedId);
    }
  }, [initialSelectedId]);

  useEffect(() => {
    setLocalQuery(externalQuery);
  }, [externalQuery]);

  useEffect(() => {
    function onKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") {
        setActivePhoto(null);
        setActiveDoc(null);
      }
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, []);

  const submittedListings = useMemo(
    () => listings.filter((item) => item.status !== "DRAFT"),
    [listings],
  );

  const tabCounts = useMemo(() => {
    const counts: Record<ListingStatus | "ALL", number> = {
      ALL: submittedListings.length,
      PENDING: 0,
      APPROVED: 0,
      REJECTED: 0,
      SUSPENDED: 0,
      DRAFT: 0,
    };
    for (const item of submittedListings) {
      counts[item.status] += 1;
    }
    return counts;
  }, [submittedListings]);

  const effectiveQuery = (onExternalQueryChange ? externalQuery : localQuery)
    .trim()
    .toLowerCase();

  const filtered = useMemo(() => {
    return submittedListings.filter((item) => {
      if (statusFilter !== "ALL" && item.status !== statusFilter) {
        return false;
      }
      if (!effectiveQuery) return true;
      return (
        (item.title ?? "").toLowerCase().includes(effectiveQuery) ||
        (item.locality ?? "").toLowerCase().includes(effectiveQuery) ||
        (item.owner_name ?? "").toLowerCase().includes(effectiveQuery) ||
        item.id.toLowerCase().includes(effectiveQuery)
      );
    });
  }, [submittedListings, statusFilter, effectiveQuery]);

  const selected =
    filtered.find((item) => item.id === selectedId) ?? filtered[0] ?? null;

  const allChecklistChecked = CHECKLIST_ITEMS.every((item) => checks[item.id]);

  function selectListing(id: string) {
    setSelectedId(id);
    setReason("");
    setReasonError(null);
    setError(null);
    setChecks({});
  }

  async function handleApprove() {
    if (!selected) return;
    if (!allChecklistChecked) return;
    if (!reason.trim()) {
      setReasonError("Enter a review reason before approving.");
      return;
    }
    setSubmitting(true);
    setError(null);
    setReasonError(null);
    try {
      const updated = await api.reviewListing(selected.id, "APPROVE", reason);
      updateListings((prev) =>
        prev.map((item) => (item.id === updated.id ? updated : item)),
      );
      setReason("");
      setChecks({});
      onNotify?.("Listing approved");
    } catch (err) {
      setError(err instanceof Error ? err.message : "Approval failed.");
    } finally {
      setSubmitting(false);
    }
  }

  function requestConfirm(action: "REJECT" | "SUSPEND") {
    if (!selected) return;
    if (!reason.trim()) {
      setReasonError(
        action === "REJECT"
          ? "Enter a review reason before rejecting."
          : "Enter a reason before suspending this listing.",
      );
      return;
    }
    setReasonError(null);
    setConfirmAction(action);
  }

  async function handleConfirmedAction() {
    if (!selected || !confirmAction) return;
    setSubmitting(true);
    setError(null);
    try {
      const updated =
        confirmAction === "REJECT"
          ? await api.reviewListing(selected.id, "REJECT", reason)
          : await api.suspendListing(selected.id, reason);
      updateListings((prev) =>
        prev.map((item) => (item.id === updated.id ? updated : item)),
      );
      setReason("");
      setChecks({});
      setConfirmAction(null);
      onNotify?.(
        confirmAction === "REJECT" ? "Listing rejected" : "Listing suspended",
      );
    } catch (err) {
      setError(err instanceof Error ? err.message : "Action failed.");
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
      updateListings((prev) =>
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
      onNotify?.(
        decision === "ACCEPT" ? "Document accepted" : "Document rejected",
      );
    } catch (err) {
      setError(err instanceof Error ? err.message : "Document review failed.");
    }
  }

  return (
    <div className="ops-page queue-page mx-auto flex w-full max-w-[1440px] flex-col gap-6">
      <header className="ops-page-header flex flex-wrap items-start justify-between gap-4">
        <div>
          <p className="mb-1 text-[12px] font-semibold text-route">
            Listing review
          </p>
          <h1 className="font-heading text-2xl font-bold leading-8 text-ink-900">
            Review queue
          </h1>
          <p className="mt-1 text-sm text-ink-700">
            Approval verifies completeness only and does not establish property
            title.
          </p>
        </div>
        <GlobalSearchInput
          value={onExternalQueryChange ? externalQuery : localQuery}
          onChange={(val) =>
            onExternalQueryChange
              ? onExternalQueryChange(val)
              : setLocalQuery(val)
          }
          placeholder="Search listings, localities, or owners"
          ariaLabel="Search review queue"
        />
      </header>

      {/* Underline tabs with BayLine active indicator */}
      <div
        role="tablist"
        aria-label="Filter submissions by status"
        className="ops-tabs flex flex-wrap items-center gap-6 border-b border-line"
      >
        {statusTabs.map((tab) => {
          const isSelected = statusFilter === tab.value;
          return (
            <button
              key={tab.value}
              type="button"
              role="tab"
              aria-selected={isSelected}
              onClick={() => setStatusFilter(tab.value)}
              className={`relative inline-flex h-11 items-center gap-2 font-heading text-[16px] font-semibold transition ${
                isSelected
                  ? "text-ink-900"
                  : "text-ink-500 hover:text-ink-900"
              }`}
            >
              <span>{tab.label}</span>
              <span className="font-sans text-xs font-medium text-ink-500 tabular-nums">
                {tabCounts[tab.value]}
              </span>
              {isSelected && (
                <span
                  aria-hidden="true"
                  className="bay-line absolute bottom-0 left-1/2 -translate-x-1/2"
                />
              )}
            </button>
          );
        })}
      </div>

      {error && <ErrorState message={error} onRetry={refresh} />}

      {loading ? (
        <LoadingSkeleton rows={5} />
      ) : filtered.length === 0 ? (
        <EmptyState
          variant="queue"
          title={
            statusFilter === "ALL" && !effectiveQuery
              ? "All caught up. New submissions will appear here."
              : "No listings match this filter."
          }
          action={
            statusFilter !== "ALL" || effectiveQuery ? (
              <button
                type="button"
                onClick={() => {
                  setStatusFilter("ALL");
                  if (onExternalQueryChange) onExternalQueryChange("");
                  else setLocalQuery("");
                }}
                className="inline-flex h-9 items-center rounded-[8px] border border-control-border bg-surface px-4 text-sm font-medium text-ink-900 hover:bg-ground"
              >
                Show all submissions
              </button>
            ) : undefined
          }
        />
      ) : (
        <div className="ops-review-layout grid items-start gap-6 lg:grid-cols-[290px_minmax(0,1fr)] xl:grid-cols-[290px_minmax(0,1fr)_310px]">
          {/* Queue selector (<1024px) + sticky scrollable list (>=1024px) */}
          <div>
            {/* Compact selector below 1024px */}
            <div className="ops-submission-picker rounded-xl border border-line bg-surface p-3 lg:hidden">
              <label
                htmlFor="listing-selector"
                className="mb-1.5 block text-[13px] font-medium text-ink-700"
              >
                Submission ({filtered.length})
              </label>
              <select
                id="listing-selector"
                value={selected?.id ?? ""}
                onChange={(e) => selectListing(e.target.value)}
                className="h-9 w-full rounded-[8px] border border-control-border bg-surface px-3 text-sm text-ink-900"
              >
                {filtered.map((item) => (
                  <option key={item.id} value={item.id}>
                    {item.title ?? "Untitled listing"} ·{" "}
                    {item.locality ?? "No locality"}
                  </option>
                ))}
              </select>
            </div>

            {/* Sticky scrollable list at >=1024px */}
            <div className="ops-submission-picker hidden overflow-hidden rounded-xl border border-line bg-surface lg:sticky lg:top-6 lg:flex lg:max-h-[calc(100vh-140px)] lg:flex-col">
              <div className="shrink-0 border-b border-line px-4 py-3 text-[13px] font-medium text-ink-700">
                Submissions ({filtered.length})
              </div>
              <div className="divide-y divide-line overflow-y-auto">
                {filtered.map((item) => {
                  const isSelected = selected?.id === item.id;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => selectListing(item.id)}
                      className={`flex w-full items-start gap-3 px-4 py-3 text-left transition ${
                        isSelected ? "bg-blue-50" : "hover:bg-ground"
                      }`}
                    >
                      <SubmissionThumb photo={item.photos[0]} />
                      <div className="min-w-0 flex-1">
                        <div className="truncate text-[14px] font-semibold leading-[20px] text-ink-900">
                          {item.title ?? "Untitled listing"}
                        </div>
                        <div className="truncate text-xs text-ink-500">
                          {item.locality ?? "No locality"}
                        </div>
                        <div className="mt-1.5 flex items-center justify-between gap-2">
                          <StatusBadge status={item.status} />
                          <span className="text-xs text-ink-500 tabular-nums">
                            {formatWaitDuration(item.created_at)}
                          </span>
                        </div>
                      </div>
                    </button>
                  );
                })}
              </div>
            </div>
          </div>

          {/* Middle Column: Evidence */}
          {selected && (
            <div className="min-w-0 space-y-4">
              {/* Summary header panel */}
              <section className="ops-evidence-panel rounded-xl border border-line bg-surface p-5">
                <div className="flex flex-wrap items-start justify-between gap-4">
                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center gap-2.5">
                      <StatusBadge status={selected.status} />
                      <span className="text-xs font-medium text-ink-500">
                        {formatParkingType(selected.parking_type)}
                      </span>
                    </div>
                    <h2 className="mt-2 font-heading text-xl font-bold text-ink-900">
                      {selected.title ?? "Untitled listing"}
                    </h2>
                    <p className="mt-1 text-sm text-ink-700">
                      {selected.description ?? "No description provided."}
                    </p>
                    <div className="mt-2 flex items-center gap-1.5 text-xs text-ink-500">
                      <MapPin className="h-3.5 w-3.5" strokeWidth={1.75} />
                      <span>{selected.locality ?? "Locality not set"}</span>
                    </div>
                  </div>
                  <div className="shrink-0 text-right">
                    <div className="font-heading text-2xl font-bold text-ink-900 tabular-nums">
                      {selected.hourly_rate_paise === null
                        ? "—"
                        : formatMoney(selected.hourly_rate_paise)}
                    </div>
                    <div className="text-xs text-ink-500">per hour</div>
                  </div>
                </div>
              </section>

              {/* Photo grid */}
              <section className="ops-evidence-panel rounded-xl border border-line bg-surface p-4">
                <div className="mb-3 flex items-center justify-between">
                  <div className="flex items-center gap-1.5 text-[13px] font-medium text-ink-700">
                    <ImageIcon
                      className="h-4 w-4 text-ink-500"
                      strokeWidth={1.75}
                    />
                    Photos ({selected.photos.length}/5)
                  </div>
                </div>
                {selected.photos.length === 0 ? (
                  <p className="text-sm text-ink-500">No photos attached.</p>
                ) : (
                  <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
                    {selected.photos.map((photo) => (
                      <PhotoThumbnail
                        key={photo.id}
                        photo={photo}
                        onClick={() => setActivePhoto(photo)}
                      />
                    ))}
                  </div>
                )}
              </section>

              {/* Authority document */}
              <section className="ops-evidence-panel rounded-xl border border-line bg-surface p-4">
                <div className="mb-3 flex items-center gap-1.5 text-[13px] font-medium text-ink-700">
                  <FileText
                    className="h-4 w-4 text-ink-500"
                    strokeWidth={1.75}
                  />
                  Authority document ({selected.documents.length})
                </div>
                {selected.documents.length === 0 ? (
                  <p className="text-sm text-ink-500">No document attached.</p>
                ) : (
                  <div className="divide-y divide-line">
                    {selected.documents.map((doc) => {
                      const hasViewed = Boolean(viewedDocIds[doc.id]);
                      return (
                        <div
                          key={doc.id}
                          className="flex flex-wrap items-center justify-between gap-3 py-2.5 first:pt-0 last:pb-0"
                        >
                          <div>
                            <div className="text-sm font-medium text-ink-900">
                              {formatDocumentType(doc.document_type)}
                            </div>
                            <div className="text-xs text-ink-500">
                              Status: {formatDocReviewStatus(doc.review_status)}
                            </div>
                          </div>

                          <div className="flex flex-col items-end gap-1">
                            <div className="flex flex-wrap items-center gap-2">
                              <button
                                type="button"
                                onClick={() => {
                                  setViewedDocIds((prev) => ({
                                    ...prev,
                                    [doc.id]: true,
                                  }));
                                  setActiveDoc(doc);
                                }}
                                className="inline-flex h-9 items-center gap-1.5 rounded-[8px] border border-control-border bg-surface px-3 text-sm font-medium text-ink-900 hover:bg-ground"
                              >
                                <Eye className="h-4 w-4" strokeWidth={1.75} />
                                View document
                              </button>
                              <button
                                type="button"
                                disabled={!hasViewed}
                                onClick={() =>
                                  handleDocumentReview(doc.id, "ACCEPT")
                                }
                                className="inline-flex h-9 items-center rounded-[8px] border border-control-border bg-surface px-3 text-sm font-medium text-ink-900 hover:bg-ground disabled:cursor-not-allowed disabled:opacity-50"
                              >
                                Accept
                              </button>
                              <button
                                type="button"
                                disabled={!hasViewed}
                                onClick={() =>
                                  handleDocumentReview(doc.id, "REJECT")
                                }
                                className="inline-flex h-9 items-center rounded-[8px] border border-danger-fg bg-surface px-3 text-sm font-medium text-danger-fg hover:bg-danger-bg disabled:cursor-not-allowed disabled:opacity-50"
                              >
                                Reject
                              </button>
                            </div>
                            {!hasViewed && (
                              <span className="text-xs text-ink-500">
                                Open and view the document before accepting.
                              </span>
                            )}
                          </div>
                        </div>
                      );
                    })}
                  </div>
                )}
              </section>

              {/* Map pin | Bay plan */}
              <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
                <MapPinCard
                  latitude={selected.latitude}
                  longitude={selected.longitude}
                  locality={selected.locality}
                />
                <BayPlan
                  lengthM={selected.length_m}
                  widthM={selected.width_m}
                  vehicleTypes={selected.vehicle_types}
                />
              </div>

              {/* Weekly hours */}
              <WeeklyHours hours={selected.hours} />
            </div>
          )}

          {/* Right Column: Decision Panel */}
          {selected && (
            <aside className="ops-decision-panel sticky bottom-0 z-10 rounded-xl border border-line bg-surface p-5 space-y-4 lg:sticky lg:top-6 lg:bottom-auto">
              <div className="flex items-center justify-between gap-2 border-b border-line pb-3">
                <h2 className="font-heading text-[17px] font-semibold leading-6 text-ink-900">
                  Review decision
                </h2>
                <span className="text-xs text-ink-500">
                  {selected.owner_name ?? "Owner"}
                </span>
              </div>

              {selected.review_note && (
                <div className="rounded-[8px] border border-line bg-ground p-3 text-xs text-ink-700">
                  <span className="font-semibold text-ink-900">
                    Last note:{" "}
                  </span>
                  {selected.review_note}
                </div>
              )}

              {selected.status === "PENDING" && (
                <fieldset className="space-y-2.5">
                  <legend className="text-[13px] font-medium text-ink-700">
                    Verification checklist
                  </legend>
                  {CHECKLIST_ITEMS.map((item) => (
                    <label
                      key={item.id}
                      className="flex cursor-pointer items-start gap-2.5 text-sm text-ink-900"
                    >
                      <input
                        type="checkbox"
                        checked={Boolean(checks[item.id])}
                        onChange={(e) =>
                          setChecks((prev) => ({
                            ...prev,
                            [item.id]: e.target.checked,
                          }))
                        }
                        className="mt-0.5 h-4 w-4 shrink-0 rounded border-control-border accent-blue-600"
                      />
                      <span>{item.label}</span>
                    </label>
                  ))}
                </fieldset>
              )}

              {selected.status === "PENDING" && (
                <div>
                  <label
                    htmlFor="review-reason"
                    className="mb-1.5 block text-[13px] font-medium text-ink-700"
                  >
                    Reason (required)
                  </label>
                  <textarea
                    id="review-reason"
                    rows={3}
                    value={reason}
                    onChange={(e) => {
                      setReason(e.target.value);
                      if (reasonError) setReasonError(null);
                    }}
                    placeholder="Write a clear reason for this decision"
                    className="w-full resize-none rounded-[8px] border border-control-border bg-surface p-3 text-sm text-ink-900 placeholder:text-ink-500"
                  />
                  {reasonError && (
                    <p className="mt-1 text-xs font-medium text-danger-fg">
                      {reasonError}
                    </p>
                  )}

                  {selected.status === "PENDING" && (
                    <div className="mt-2 flex flex-wrap gap-1.5">
                      {REASON_CHIPS.map((chip) => (
                        <button
                          key={chip}
                          type="button"
                          onClick={() => {
                            setReason(chip);
                            setReasonError(null);
                          }}
                          className="rounded-[8px] border border-line bg-ground px-2.5 py-1 text-xs font-medium text-ink-700 hover:border-control-border hover:text-ink-900"
                        >
                          {chip}
                        </button>
                      ))}
                    </div>
                  )}
                </div>
              )}

              {selected.status === "PENDING" && (
                <div className="space-y-2 pt-1">
                  <div>
                    <button
                      type="button"
                      disabled={!allChecklistChecked || submitting}
                      onClick={handleApprove}
                      className="inline-flex h-9 w-full items-center justify-center gap-1.5 rounded-[8px] bg-blue-600 px-4 text-sm font-medium text-surface transition hover:bg-blue-700 disabled:cursor-not-allowed disabled:opacity-50"
                    >
                      <CheckCircle2 className="h-4 w-4" strokeWidth={1.75} />
                      Approve listing
                    </button>
                    {!allChecklistChecked && (
                      <p className="mt-1 text-xs text-ink-500">
                        Complete all 5 checklist items to approve.
                      </p>
                    )}
                  </div>

                  <button
                    type="button"
                    disabled={submitting}
                    onClick={() => requestConfirm("REJECT")}
                    className="inline-flex h-9 w-full items-center justify-center gap-1.5 rounded-[8px] border border-danger-fg bg-surface px-4 text-sm font-medium text-danger-fg transition hover:bg-danger-bg disabled:cursor-not-allowed disabled:opacity-50"
                  >
                    Reject listing
                  </button>
                </div>
              )}

              {selected.status === "APPROVED" && (
                <div className="rounded-[8px] border border-line bg-ground p-3 text-xs text-ink-700">
                  <div className="flex items-center gap-1.5 font-semibold text-ink-900">
                    <CheckCircle2
                      className="h-4 w-4 text-success-fg"
                      strokeWidth={1.75}
                    />
                    Approved &amp; live
                  </div>
                  <p className="mt-1 leading-relaxed text-ink-600">
                    This submission is read-only for audit. You can inspect all
                    photos and attachments, and it cannot be declined after
                    approval.
                  </p>
                </div>
              )}

              {(selected.status === "REJECTED" ||
                selected.status === "SUSPENDED" ||
                selected.status === "DRAFT") && (
                <p className="text-xs text-ink-500">
                  This listing is read-only in its current status.
                </p>
              )}
            </aside>
          )}
        </div>
      )}

      {/* Full-screen Photo Lightbox */}
      <AnimatePresence>
        {activePhoto && (
          <div
            role="dialog"
            aria-modal="true"
            aria-label="Photo viewer"
            className="fixed inset-0 z-50 flex items-center justify-center p-4"
          >
            <motion.div
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              transition={{ duration: 0.14 }}
              className="fixed inset-0 bg-ink-900/75"
              onClick={() => setActivePhoto(null)}
            />
            <motion.div
              initial={{ opacity: 0, scale: 0.98 }}
              animate={{ opacity: 1, scale: 1 }}
              exit={{ opacity: 0, scale: 0.98 }}
              transition={{ duration: 0.14 }}
              className="shadow-float relative z-10 w-full max-w-3xl overflow-hidden rounded-xl border border-line bg-surface"
            >
              <div className="flex items-center justify-between border-b border-line px-4 py-3">
                <span className="text-sm font-medium text-ink-900">
                  Photo {activePhoto.display_order}
                </span>
                <button
                  type="button"
                  aria-label="Close photo viewer"
                  onClick={() => setActivePhoto(null)}
                  className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-ink-500 hover:bg-ground hover:text-ink-900"
                >
                  <X className="h-4 w-4" strokeWidth={1.75} />
                </button>
              </div>
              <PhotoLightboxBody photo={activePhoto} />
            </motion.div>
          </div>
        )}
      </AnimatePresence>

      {/* Document Viewer Modal */}
      <AnimatePresence>
        {activeDoc && (
          <div
            role="dialog"
            aria-modal="true"
            aria-label="Document viewer"
            className="fixed inset-0 z-50 flex items-center justify-center p-4"
          >
            <motion.div
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              transition={{ duration: 0.14 }}
              className="fixed inset-0 bg-ink-900/50"
              onClick={() => setActiveDoc(null)}
            />
            <motion.div
              initial={{ opacity: 0, scale: 0.98 }}
              animate={{ opacity: 1, scale: 1 }}
              exit={{ opacity: 0, scale: 0.98 }}
              transition={{ duration: 0.14 }}
              className="shadow-float relative z-10 w-full max-w-2xl overflow-hidden rounded-xl border border-line bg-surface"
            >
              <div className="flex items-center justify-between border-b border-line px-5 py-3.5">
                <div>
                  <h2 className="font-heading text-[17px] font-semibold text-ink-900">
                    {formatDocumentType(activeDoc.document_type)}
                  </h2>
                  <p className="text-xs text-ink-500">
                    {activeDoc.storage_path.split("/").pop()}
                  </p>
                </div>
                <button
                  type="button"
                  aria-label="Close document viewer"
                  onClick={() => setActiveDoc(null)}
                  className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-ink-500 hover:bg-ground hover:text-ink-900"
                >
                  <X className="h-4 w-4" strokeWidth={1.75} />
                </button>
              </div>
              <DocumentViewerBody doc={activeDoc} />
              <div className="flex justify-end gap-2 border-t border-line px-5 py-3">
                <button
                  type="button"
                  onClick={() => setActiveDoc(null)}
                  className="inline-flex h-9 items-center rounded-[8px] border border-control-border bg-surface px-4 text-sm font-medium text-ink-900 hover:bg-ground"
                >
                  Close
                </button>
              </div>
            </motion.div>
          </div>
        )}
      </AnimatePresence>

      {/* Confirm Dialog for Reject / Suspend */}
      <ConfirmDialog
        open={confirmAction !== null}
        title={
          confirmAction === "REJECT"
            ? `Reject ${selected?.title ?? "listing"}?`
            : `Suspend ${selected?.title ?? "listing"}?`
        }
        description={
          confirmAction === "REJECT"
            ? "The listing will be rejected and remain inactive."
            : "The listing will be suspended. Existing reservations are not cancelled automatically."
        }
        confirmLabel={
          confirmAction === "REJECT" ? "Reject listing" : "Suspend listing"
        }
        submitting={submitting}
        onConfirm={handleConfirmedAction}
        onCancel={() => setConfirmAction(null)}
      />
    </div>
  );
}
