import { useEffect, useMemo, useRef, useState } from "react";
import {
  AlertTriangle,
  ArrowLeft,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  ExternalLink,
  Eye,
  FileText,
  Image as ImageIcon,
  Keyboard,
  MapPin,
  RefreshCw,
  Search,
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
import {
  computeQualityFlags,
  type FlagSectionId,
} from "../utils/qualityFlags";
import { readQueryParam, writeQueryParams } from "../utils/urlState";
import { BarrierMoment, type BarrierMode } from "./BarrierMoment";
import { BayPlan } from "./BayPlan";
import { EmptyState } from "./EmptyState";
import {
  ConfirmDialog,
  ErrorState,
  LoadingSkeleton,
} from "./FeedbackStates";
import { MapPinCard } from "./MapPinCard";
import { PageHeader } from "./shell/PageHeader";
import { StatusBadge } from "./StatusBadge";
import { WeeklyHours } from "./WeeklyHours";

const statusTabs: Array<{ value: ListingStatus | "ALL"; label: string }> = [
  { value: "PENDING", label: "Pending" },
  { value: "APPROVED", label: "Approved" },
  { value: "REJECTED", label: "Rejected" },
  { value: "SUSPENDED", label: "Suspended" },
  { value: "ALL", label: "All" },
];

type SortOrder = "oldest" | "newest" | "price_asc" | "price_desc";

const VALID_STATUS_FILTERS: Array<ListingStatus | "ALL"> = [
  "PENDING",
  "APPROVED",
  "REJECTED",
  "SUSPENDED",
  "ALL",
];

function isWaitingOver24h(iso: string | null | undefined): boolean {
  if (!iso) return false;
  const created = new Date(iso).getTime();
  if (Number.isNaN(created)) return false;
  return Date.now() - created > 24 * 60 * 60 * 1000;
}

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
  "Add clearer photos",
  "Attach authority document",
  "Fix the address",
  "Correct the map pin",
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
    <div className="flex h-12 w-12 shrink-0 items-center justify-center overflow-hidden rounded-[8px] border border-border bg-muted text-muted-foreground">
      {url && !failed ? (
        <img
          src={url}
          alt=""
          onError={() => setFailed(true)}
          className="h-full w-full object-cover"
        />
      ) : (
        <ImageIcon className="h-[18px] w-[18px]" strokeWidth={1.75} />
      )}
    </div>
  );
}

function PhotoThumbnail({
  photo,
  onClick,
  onErrorChange,
  large = false,
}: {
  photo: ListingPhoto;
  onClick: () => void;
  onErrorChange?: (photoId: string, failed: boolean) => void;
  large?: boolean;
}) {
  const [imgFailed, setImgFailed] = useState(false);
  const [retryKey, setRetryKey] = useState(0);
  const { url, loading } = useSignedMediaUrl(photo.storage_path);
  const fileName = cleanFileName(photo.storage_path);

  function handleError() {
    setImgFailed(true);
    onErrorChange?.(photo.id, true);
  }

  function handleRetry(e: React.MouseEvent) {
    e.stopPropagation();
    signedUrlCache.delete(photo.storage_path);
    setImgFailed(false);
    onErrorChange?.(photo.id, false);
    setRetryKey((k) => k + 1);
  }

  return (
    <div
      className={`group relative w-full overflow-hidden rounded-[8px] border border-border bg-muted ${
        large ? "aspect-[16/9]" : "aspect-[16/10]"
      }`}
    >
      {url && !imgFailed ? (
        <button
          type="button"
          onClick={onClick}
          aria-label={`View photo ${photo.display_order}: ${fileName}`}
          className="h-full w-full text-left"
        >
          <img
            key={retryKey}
            src={url}
            alt={`Parking bay view ${photo.display_order}`}
            onError={handleError}
            className="h-full w-full object-cover"
          />
          <span className="absolute right-2 bottom-2 inline-flex items-center gap-1 rounded-[6px] bg-foreground/75 px-2 py-0.5 text-[12px] font-medium text-background opacity-0 transition group-hover:opacity-100 group-focus-visible:opacity-100">
            <Eye className="h-3.5 w-3.5" strokeWidth={1.75} />
            View
          </span>
        </button>
      ) : (
        <div className="flex h-full w-full flex-col items-center justify-center gap-1.5 px-3 text-center text-muted-foreground">
          <ImageIcon className="h-6 w-6" strokeWidth={1.75} />
          <span className="max-w-full truncate text-[12px] font-medium text-foreground">
            {loading
              ? "Loading photo..."
              : imgFailed
                ? "Photo could not load"
                : fileName}
          </span>
          {imgFailed && (
            <button
              type="button"
              onClick={handleRetry}
              className="mt-1 inline-flex h-8 items-center gap-1 rounded-[8px] border border-border bg-card px-2.5 text-[12px] font-medium text-foreground hover:bg-accent"
            >
              <RefreshCw className="h-3.5 w-3.5" strokeWidth={1.75} />
              Retry
            </button>
          )}
        </div>
      )}
    </div>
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
  const [statusFilter, setStatusFilter] = useState<ListingStatus | "ALL">(() => {
    const param = readQueryParam("tab")?.toUpperCase();
    if (param && VALID_STATUS_FILTERS.includes(param as ListingStatus | "ALL")) {
      return param as ListingStatus | "ALL";
    }
    return initialFilter;
  });
  const [sortOrder, setSortOrder] = useState<SortOrder>(() => {
    const param = readQueryParam("sort");
    if (
      param === "oldest" ||
      param === "newest" ||
      param === "price_asc" ||
      param === "price_desc"
    ) {
      return param;
    }
    return "oldest";
  });
  const [selectedId, setSelectedId] = useState<string | null>(
    () => initialSelectedId ?? readQueryParam("listing"),
  );
  const [mobileDetailOpen, setMobileDetailOpen] = useState(false);
  const [hasUserPickedTab, setHasUserPickedTab] = useState(
    () => Boolean(readQueryParam("tab")) || initialFilter !== "ALL",
  );
  const [localQuery, setLocalQuery] = useState(
    () => externalQuery || readQueryParam("q") || "",
  );
  const [reason, setReason] = useState("");
  const [reasonError, setReasonError] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(!externalListings);
  const [submitting, setSubmitting] = useState(false);

  const [checks, setChecks] = useState<Record<string, boolean>>({});
  const [viewedDocIds, setViewedDocIds] = useState<Record<string, boolean>>({});
  const [failedPhotoIds, setFailedPhotoIds] = useState<Record<string, boolean>>({});
  const [activePhoto, setActivePhoto] = useState<ListingPhoto | null>(null);
  const [activeDoc, setActiveDoc] = useState<ListingDocument | null>(null);
  const [shortcutsOpen, setShortcutsOpen] = useState(false);
  const [approveConfirmOpen, setApproveConfirmOpen] = useState(false);
  const [barrierMode, setBarrierMode] = useState<BarrierMode | null>(null);
  const [confirmAction, setConfirmAction] = useState<
    "REJECT" | "SUSPEND" | null
  >(null);
  const reasonInputRef = useRef<HTMLTextAreaElement>(null);
  const detailScrollRef = useRef<HTMLDivElement>(null);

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
    if (initialFilter !== "ALL") {
      setStatusFilter(initialFilter);
      setHasUserPickedTab(true);
    }
  }, [initialFilter]);

  useEffect(() => {
    if (initialSelectedId) {
      setSelectedId(initialSelectedId);
      setMobileDetailOpen(true);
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

  // Default tab: Pending if count > 0, else All
  useEffect(() => {
    if (loading || hasUserPickedTab || submittedListings.length === 0) return;
    const hasPending = submittedListings.some((l) => l.status === "PENDING");
    setStatusFilter(hasPending ? "PENDING" : "ALL");
  }, [loading, hasUserPickedTab, submittedListings]);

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
    const list = submittedListings.filter((item) => {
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

    return [...list].sort((a, b) => {
      if (sortOrder === "oldest") {
        return (
          new Date(a.created_at).getTime() - new Date(b.created_at).getTime()
        );
      }
      if (sortOrder === "newest") {
        return (
          new Date(b.created_at).getTime() - new Date(a.created_at).getTime()
        );
      }
      if (sortOrder === "price_asc") {
        return (
          (a.hourly_rate_paise ?? Number.MAX_SAFE_INTEGER) -
          (b.hourly_rate_paise ?? Number.MAX_SAFE_INTEGER)
        );
      }
      return (b.hourly_rate_paise ?? -1) - (a.hourly_rate_paise ?? -1);
    });
  }, [submittedListings, statusFilter, effectiveQuery, sortOrder]);

  const selected =
    filtered.find((item) => item.id === selectedId) ?? filtered[0] ?? null;

  const qualityFlags = useMemo(
    () =>
      selected
        ? computeQualityFlags(selected, submittedListings, failedPhotoIds)
        : [],
    [selected, submittedListings, failedPhotoIds],
  );

  function jumpToSection(sectionId: FlagSectionId) {
    const target = detailScrollRef.current?.querySelector(`#${sectionId}`);
    if (target && typeof target.scrollIntoView === "function") {
      target.scrollIntoView({ behavior: "smooth", block: "start" });
    }
  }

  function handlePhotoErrorChange(photoId: string, failed: boolean) {
    setFailedPhotoIds((prev) => {
      if (Boolean(prev[photoId]) === failed) return prev;
      return { ...prev, [photoId]: failed };
    });
  }

  useEffect(() => {
    writeQueryParams({
      tab: statusFilter,
      sort: sortOrder === "oldest" ? null : sortOrder,
      q: effectiveQuery || null,
      listing: selected?.id ?? null,
    });
  }, [statusFilter, sortOrder, effectiveQuery, selected?.id]);

  // Keyboard shortcuts: J/K next/prev, A approve dialog, R focus note, ? help
  // Lightbox arrow navigation when photo viewer is open
  useEffect(() => {
    function onKeyDown(e: KeyboardEvent) {
      if (activePhoto && selected && selected.photos.length > 1) {
        const idx = selected.photos.findIndex((p) => p.id === activePhoto.id);
        if (idx !== -1 && e.key === "ArrowRight") {
          e.preventDefault();
          setActivePhoto(selected.photos[(idx + 1) % selected.photos.length]);
          return;
        }
        if (idx !== -1 && e.key === "ArrowLeft") {
          e.preventDefault();
          setActivePhoto(
            selected.photos[
              (idx - 1 + selected.photos.length) % selected.photos.length
            ],
          );
          return;
        }
      }

      if (e.key === "Escape") {
        setShortcutsOpen(false);
        setApproveConfirmOpen(false);
        return;
      }

      const target = e.target as HTMLElement | null;
      const tag = target?.tagName?.toLowerCase();
      const isTyping =
        tag === "input" ||
        tag === "textarea" ||
        tag === "select" ||
        Boolean(target?.isContentEditable);
      if (isTyping || e.ctrlKey || e.metaKey || e.altKey) return;

      if (e.key === "?") {
        e.preventDefault();
        setShortcutsOpen((open) => !open);
        return;
      }
      if (filtered.length === 0) return;

      const currentIdx = selected
        ? filtered.findIndex((item) => item.id === selected.id)
        : 0;
      if (e.key.toLowerCase() === "j") {
        e.preventDefault();
        const next = filtered[(currentIdx + 1) % filtered.length];
        if (next) selectListing(next.id);
      } else if (e.key.toLowerCase() === "k") {
        e.preventDefault();
        const prev =
          filtered[(currentIdx - 1 + filtered.length) % filtered.length];
        if (prev) selectListing(prev.id);
      } else if (
        e.key.toLowerCase() === "a" &&
        selected?.status === "PENDING"
      ) {
        e.preventDefault();
        requestApprove();
      } else if (
        e.key.toLowerCase() === "r" &&
        selected?.status === "PENDING"
      ) {
        e.preventDefault();
        reasonInputRef.current?.focus();
      }
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  });

  const allChecklistChecked = CHECKLIST_ITEMS.every((item) => checks[item.id]);

  function selectListing(id: string) {
    setSelectedId(id);
    setMobileDetailOpen(true);
    setReason("");
    setReasonError(null);
    setError(null);
    setChecks({});
  }

  function selectNextPending(excludeId: string) {
    const nextPending = submittedListings.find(
      (item) => item.status === "PENDING" && item.id !== excludeId,
    );
    if (nextPending) {
      setSelectedId(nextPending.id);
    }
  }

  function requestApprove() {
    if (!selected) return;
    if (!allChecklistChecked) return;
    if (!reason.trim()) {
      setReasonError("Enter a review reason before approving.");
      return;
    }
    setReasonError(null);
    setApproveConfirmOpen(true);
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
      setApproveConfirmOpen(false);
      setReason("");
      setChecks({});
      setBarrierMode("approve");
      window.setTimeout(() => setBarrierMode(null), 1600);
      onNotify?.("Listing approved");
      selectNextPending(selected.id);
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
      if (confirmAction === "REJECT") {
        setBarrierMode("reject");
        window.setTimeout(() => setBarrierMode(null), 1200);
      }
      onNotify?.(
        confirmAction === "REJECT" ? "Listing rejected" : "Listing suspended",
      );
      selectNextPending(selected.id);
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
    <div className="flex w-full flex-col min-[900px]:h-[calc(100dvh-var(--shell-top,0px))] min-[900px]:overflow-hidden">
      {/* Page title + toolbar row: status tabs + sort */}
      <div className="shrink-0 space-y-2 border-b border-border bg-card px-4 py-3 sm:px-6">
        <PageHeader
          title="Review queue"
          toolbar={
            <label className="flex items-center gap-2 text-[13px] text-muted-foreground">
              <span>Sort</span>
              <select
                aria-label="Sort listings"
                value={sortOrder}
                onChange={(e) => setSortOrder(e.target.value as SortOrder)}
                className="h-9 rounded-[8px] border border-input bg-card px-2.5 text-[13px] font-medium text-foreground focus:border-ring focus:outline-none"
              >
                <option value="oldest">Oldest first</option>
                <option value="newest">Newest first</option>
                <option value="price_asc">Price: low to high</option>
                <option value="price_desc">Price: high to low</option>
              </select>
            </label>
          }
        />
        <div
          role="tablist"
          aria-label="Filter submissions by status"
          className="flex flex-wrap items-center gap-1 overflow-x-auto"
        >
          {statusTabs.map((tab) => {
            const isSelected = statusFilter === tab.value;
            return (
              <button
                key={tab.value}
                type="button"
                role="tab"
                aria-selected={isSelected}
                onClick={() => {
                  setHasUserPickedTab(true);
                  setStatusFilter(tab.value);
                  setMobileDetailOpen(false);
                }}
                className={`relative inline-flex h-9 items-center gap-1.5 rounded-[8px] px-3 text-[13px] font-medium whitespace-nowrap transition-colors ${
                  isSelected
                    ? "bg-primary-soft text-primary"
                    : "text-muted-foreground hover:bg-accent hover:text-foreground"
                }`}
              >
                <span>{tab.label}</span>
                <span className="text-[12px] tabular-nums opacity-80">
                  {tabCounts[tab.value]}
                </span>
                {isSelected && (
                  <motion.span
                    layoutId="queue-tab-indicator"
                    transition={{ duration: 0.2, ease: [0.2, 0, 0, 1] }}
                    aria-hidden="true"
                    className="absolute right-2 bottom-0 left-2 h-[2px] rounded-full bg-primary"
                  />
                )}
              </button>
            );
          })}
        </div>
      </div>

      {error && (
        <div className="shrink-0 px-4 pt-3 sm:px-6">
          <ErrorState message={error} onRetry={refresh} />
        </div>
      )}

      {loading ? (
        <div className="p-4 sm:p-6">
          <LoadingSkeleton rows={5} />
        </div>
      ) : filtered.length === 0 ? (
        <div className="p-4 sm:p-6">
          <EmptyState
            variant="queue"
            title={
              statusFilter === "ALL" && !effectiveQuery
                ? "All caught up. New submissions will appear here."
                : "No listings match this filter."
            }
            action={
              <div className="flex flex-col items-center gap-3">
                {statusFilter === "PENDING" && !effectiveQuery && (
                  <BarrierMoment mode="cleared" />
                )}
                {(statusFilter !== "ALL" || effectiveQuery) && (
                  <button
                    type="button"
                    onClick={() => {
                      setHasUserPickedTab(true);
                      setStatusFilter("ALL");
                      if (onExternalQueryChange) onExternalQueryChange("");
                      else setLocalQuery("");
                    }}
                    className="inline-flex h-9 items-center rounded-[8px] border border-border bg-card px-4 text-sm font-medium text-foreground hover:bg-accent"
                  >
                    Show all submissions
                  </button>
                )}
              </div>
            }
          />
        </div>
      ) : (
        <div className="grid min-h-0 flex-1 grid-cols-1 min-[900px]:grid-cols-[300px_minmax(0,1fr)] xl:grid-cols-[320px_minmax(0,1fr)_340px]">
          {/* Left column: Search + 72px scrollable list */}
          <section
            aria-label="Submissions list"
            className={`min-h-0 flex-col border-r border-border bg-card ${
              mobileDetailOpen ? "hidden min-[900px]:flex" : "flex"
            }`}
          >
            <div className="shrink-0 border-b border-border p-3">
              <div className="relative">
                <Search
                  className="pointer-events-none absolute top-1/2 left-2.5 h-4 w-4 -translate-y-1/2 text-muted-foreground"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <input
                  type="search"
                  value={onExternalQueryChange ? externalQuery : localQuery}
                  onChange={(e) =>
                    onExternalQueryChange
                      ? onExternalQueryChange(e.target.value)
                      : setLocalQuery(e.target.value)
                  }
                  placeholder="Search listings, localities..."
                  aria-label="Search review queue"
                  className="h-9 w-full rounded-[8px] border border-input bg-background pr-3 pl-8 text-[13px] text-foreground placeholder:text-muted-foreground focus:border-ring focus:outline-none"
                />
              </div>
              <p className="mt-2 text-[12px] text-muted-foreground tabular-nums">
                {filtered.length} {filtered.length === 1 ? "listing" : "listings"}
              </p>
            </div>

            <div className="min-h-0 flex-1 divide-y divide-border overflow-y-auto">
              <AnimatePresence initial={false}>
                {filtered.map((item) => {
                  const isSelected = selected?.id === item.id;
                  const overdue =
                    item.status === "PENDING" && isWaitingOver24h(item.created_at);
                  return (
                    <motion.button
                      key={item.id}
                      type="button"
                      layout
                      initial={{ opacity: 0 }}
                      animate={{ opacity: 1 }}
                      exit={{ opacity: 0, height: 0 }}
                      transition={{ duration: 0.22, ease: [0.2, 0, 0, 1] }}
                      aria-current={isSelected ? "true" : undefined}
                      onClick={() => selectListing(item.id)}
                      className={`flex h-[72px] w-full items-center gap-3 overflow-hidden px-3 text-left transition-colors ${
                        isSelected
                          ? "bay-brackets bg-primary-soft/60"
                          : "hover:bg-accent"
                      }`}
                    >
                      <SubmissionThumb photo={item.photos[0]} />
                      <div className="min-w-0 flex-1">
                        <div className="flex items-center justify-between gap-2">
                          <span className="truncate text-[14px] font-semibold leading-5 text-foreground">
                            {item.title ?? "Untitled listing"}
                          </span>
                          <span className="shrink-0 text-[12px] font-semibold text-foreground tabular-nums">
                            {item.hourly_rate_paise === null
                              ? "—"
                              : `${formatMoney(item.hourly_rate_paise)}/hr`}
                          </span>
                        </div>
                        <div className="truncate text-[12px] text-muted-foreground">
                          {item.locality ?? "Locality not set"}
                        </div>
                        <div className="mt-1 flex items-center justify-between gap-2">
                          <StatusBadge status={item.status} />
                          <span
                            className={`text-[12px] tabular-nums ${
                              overdue
                                ? "font-semibold text-warning"
                                : "text-muted-foreground"
                            }`}
                          >
                            {formatWaitDuration(item.created_at)}
                          </span>
                        </div>
                      </div>
                    </motion.button>
                  );
                })}
              </AnimatePresence>
            </div>
          </section>

          {/* Middle Column: Detail (scrolls independently) */}
          {selected && (
            <div
              ref={detailScrollRef}
              className={`min-h-0 min-w-0 flex-1 space-y-4 overflow-y-auto bg-background p-4 sm:p-5 ${
                mobileDetailOpen ? "block" : "hidden min-[900px]:block"
              }`}
            >
              <div className="flex items-center justify-between gap-2">
                <button
                  type="button"
                  onClick={() => setMobileDetailOpen(false)}
                  className="inline-flex h-9 items-center gap-1.5 rounded-[8px] border border-border bg-card px-3 text-[13px] font-medium text-foreground hover:bg-accent min-[900px]:hidden"
                >
                  <ArrowLeft className="h-4 w-4" strokeWidth={1.75} />
                  Back to list
                </button>
                <button
                  type="button"
                  onClick={() => setShortcutsOpen(true)}
                  aria-label="Keyboard shortcuts"
                  title="Keyboard shortcuts (?)"
                  className="ml-auto inline-flex h-8 items-center gap-1.5 rounded-[8px] border border-border bg-card px-2.5 text-[12px] font-medium text-muted-foreground hover:bg-accent hover:text-foreground"
                >
                  <Keyboard className="h-3.5 w-3.5" strokeWidth={1.75} />
                  <span>Shortcuts</span>
                  <kbd className="rounded border border-border bg-muted px-1 font-mono text-[11px]">
                    ?
                  </kbd>
                </button>
              </div>
              {/* Summary header panel */}
              <section
                id="section-header"
                className="rounded-[12px] border border-border bg-card p-4 sm:p-5"
              >
                <div className="flex flex-wrap items-start justify-between gap-4">
                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <StatusBadge status={selected.status} />
                      <span className="text-[12px] font-medium text-muted-foreground">
                        {formatParkingType(selected.parking_type)}
                      </span>
                      {selected.vehicle_types.length > 0 && (
                        <span className="text-[12px] text-muted-foreground">
                          · {selected.vehicle_types.join(", ")}
                        </span>
                      )}
                    </div>
                    <h2 className="mt-2 font-heading text-[20px] font-bold text-foreground">
                      {selected.title ?? "Untitled listing"}
                    </h2>
                    <p className="mt-1 text-sm text-muted-foreground">
                      {selected.description?.trim()
                        ? selected.description
                        : "No description provided."}
                    </p>
                    <div className="mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-[12px] text-muted-foreground">
                      <span className="inline-flex items-center gap-1">
                        <MapPin className="h-3.5 w-3.5" strokeWidth={1.75} />
                        {selected.locality ?? "Locality not set"}
                      </span>
                      {selected.address_private && (
                        <span>{selected.address_private}</span>
                      )}
                    </div>
                  </div>
                  <div className="shrink-0 text-right">
                    <div className="font-heading text-[24px] font-bold text-foreground tabular-nums">
                      {selected.hourly_rate_paise === null
                        ? "—"
                        : formatMoney(selected.hourly_rate_paise)}
                    </div>
                    <div className="text-[12px] text-muted-foreground">
                      per hour
                    </div>
                  </div>
                </div>

                {qualityFlags.length > 0 && (
                  <div className="mt-4 flex flex-wrap gap-2 border-t border-border pt-3">
                    {qualityFlags.map((flag) => (
                      <button
                        key={flag.id}
                        type="button"
                        onClick={() => jumpToSection(flag.sectionId)}
                        className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[12px] font-medium transition-opacity hover:opacity-85 ${
                          flag.severity === "danger"
                            ? "bg-danger-bg text-danger"
                            : "bg-warning-bg text-warning"
                        }`}
                      >
                        <AlertTriangle
                          className="h-3.5 w-3.5 shrink-0"
                          strokeWidth={1.75}
                        />
                        {flag.label}
                      </button>
                    ))}
                  </div>
                )}
              </section>

              {/* Photos: 1 large image + thumbnails */}
              <section
                id="section-photos"
                className="rounded-[12px] border border-border bg-card p-4"
              >
                <div className="mb-3 flex items-center justify-between">
                  <div className="flex items-center gap-1.5 text-[13px] font-semibold text-foreground">
                    <ImageIcon
                      className="h-4 w-4 text-muted-foreground"
                      strokeWidth={1.75}
                    />
                    Photos ({selected.photos.length}/5)
                  </div>
                </div>
                {selected.photos.length === 0 ? (
                  <p className="inline-flex items-center gap-1.5 text-[13px] text-warning">
                    <AlertTriangle className="h-4 w-4" strokeWidth={1.75} />
                    No photos attached.
                  </p>
                ) : (
                  <div className="space-y-3">
                    <PhotoThumbnail
                      photo={selected.photos[0]}
                      large
                      onErrorChange={handlePhotoErrorChange}
                      onClick={() => setActivePhoto(selected.photos[0])}
                    />
                    {selected.photos.length > 1 && (
                      <div className="grid grid-cols-3 gap-2 sm:grid-cols-4">
                        {selected.photos.slice(1).map((photo) => (
                          <PhotoThumbnail
                            key={photo.id}
                            photo={photo}
                            onErrorChange={handlePhotoErrorChange}
                            onClick={() => setActivePhoto(photo)}
                          />
                        ))}
                      </div>
                    )}
                  </div>
                )}
              </section>

              {/* Authority document (compact warning line when missing) */}
              {selected.documents.length === 0 ? (
                <section
                  id="section-document"
                  className="flex items-center gap-2 rounded-[10px] border border-border bg-warning-bg px-3.5 py-2.5 text-[13px] font-medium text-warning"
                >
                  <AlertTriangle
                    className="h-4 w-4 shrink-0"
                    strokeWidth={1.75}
                  />
                  <span>No authority document attached.</span>
                </section>
              ) : (
                <section
                  id="section-document"
                  className="rounded-[12px] border border-border bg-card p-4"
                >
                  <div className="mb-3 flex items-center gap-1.5 text-[13px] font-semibold text-foreground">
                    <FileText
                      className="h-4 w-4 text-muted-foreground"
                      strokeWidth={1.75}
                    />
                    Authority document ({selected.documents.length})
                  </div>
                  <div className="divide-y divide-border">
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
                </section>
              )}

              {/* Map pin | Bay plan */}
              <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
                <div id="section-map">
                  <MapPinCard
                    latitude={selected.latitude}
                    longitude={selected.longitude}
                    locality={selected.locality}
                    listing={selected}
                  />
                </div>
                <div id="section-bay">
                  <BayPlan
                    lengthM={selected.length_m}
                    widthM={selected.width_m}
                    vehicleTypes={selected.vehicle_types}
                  />
                </div>
              </div>

              {/* Weekly hours */}
              <WeeklyHours hours={selected.hours} />
            </div>
          )}

          {/* Right Column: Decision Panel (340px sticky rail on >=1280px, sticky bottom bar below) */}
          {selected && (
            <aside
              className={`min-h-0 space-y-4 overflow-y-auto border-t border-border bg-card p-4 xl:border-t-0 xl:border-l xl:p-5 ${
                mobileDetailOpen
                  ? "sticky bottom-0 z-10 block xl:static"
                  : "hidden min-[900px]:sticky min-[900px]:bottom-0 min-[900px]:z-10 min-[900px]:block min-[900px]:col-start-2 xl:static xl:col-start-auto"
              }`}
            >
              <div className="flex items-center justify-between gap-2 border-b border-line pb-3">
                <h2 className="font-heading text-[17px] font-semibold leading-6 text-ink-900">
                  Review decision
                </h2>
                <span className="text-xs text-ink-500">
                  {selected.owner_name ?? "Owner"}
                </span>
              </div>

              {barrierMode && <BarrierMoment mode={barrierMode} />}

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
                  <legend className="text-[13px] font-semibold text-foreground">
                    Verification checklist
                  </legend>
                  <p className="text-[12px] text-muted-foreground">
                    Local helper ticks (not saved to server).
                  </p>
                  {CHECKLIST_ITEMS.map((item) => (
                    <label
                      key={item.id}
                      className="flex cursor-pointer items-start gap-2.5 text-sm text-foreground"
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
                        className="mt-0.5 h-4 w-4 shrink-0 rounded border-input accent-primary"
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
                    className="mb-1.5 block text-[13px] font-semibold text-foreground"
                  >
                    Reason (required)
                  </label>
                  <textarea
                    ref={reasonInputRef}
                    id="review-reason"
                    rows={3}
                    value={reason}
                    onChange={(e) => {
                      setReason(e.target.value);
                      if (reasonError) setReasonError(null);
                    }}
                    placeholder="Write a clear reason for this decision"
                    className="w-full resize-none rounded-[8px] border border-input bg-background p-3 text-sm text-foreground placeholder:text-muted-foreground focus:border-ring focus:outline-none"
                  />
                  {reasonError && (
                    <p className="mt-1 text-[12px] font-medium text-danger">
                      {reasonError}
                    </p>
                  )}

                  <div className="mt-2 flex flex-wrap gap-1.5">
                    {REASON_CHIPS.map((chip) => (
                      <button
                        key={chip}
                        type="button"
                        onClick={() => {
                          setReason(chip);
                          setReasonError(null);
                        }}
                        className="rounded-full border border-border bg-secondary px-2.5 py-1 text-[12px] font-medium text-secondary-foreground hover:bg-accent"
                      >
                        {chip}
                      </button>
                    ))}
                  </div>
                </div>
              )}

              {selected.status === "PENDING" && (
                <div className="space-y-2.5 pt-1">
                  <div>
                    <button
                      type="button"
                      disabled={!allChecklistChecked || submitting}
                      onClick={requestApprove}
                      className="inline-flex h-10 w-full items-center justify-center gap-1.5 rounded-[8px] bg-primary px-4 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary-hover disabled:cursor-not-allowed disabled:opacity-50"
                    >
                      <CheckCircle2 className="h-4 w-4" strokeWidth={1.75} />
                      Approve listing
                    </button>
                    {!allChecklistChecked && (
                      <p className="mt-1 text-[12px] text-muted-foreground">
                        Complete all 5 checklist items to approve.
                      </p>
                    )}
                  </div>

                  <button
                    type="button"
                    disabled={submitting}
                    onClick={() => requestConfirm("REJECT")}
                    className="inline-flex h-10 w-full items-center justify-center gap-1.5 rounded-[8px] border border-destructive bg-card px-4 text-sm font-medium text-destructive transition-colors hover:bg-danger-bg disabled:cursor-not-allowed disabled:opacity-50"
                  >
                    Reject listing
                  </button>

                  <p className="text-[12px] leading-snug text-muted-foreground">
                    Approval verifies completeness only and does not establish
                    property title.
                  </p>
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
              <div className="flex items-center justify-between border-b border-border px-4 py-3">
                <span className="text-sm font-medium text-foreground">
                  Photo {activePhoto.display_order}
                </span>
                <div className="flex items-center gap-1">
                  {selected && selected.photos.length > 1 && (
                    <>
                      <button
                        type="button"
                        aria-label="Previous photo"
                        onClick={() => {
                          const idx = selected.photos.findIndex(
                            (p) => p.id === activePhoto.id,
                          );
                          setActivePhoto(
                            selected.photos[
                              (idx - 1 + selected.photos.length) %
                                selected.photos.length
                            ],
                          );
                        }}
                        className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-muted-foreground hover:bg-accent hover:text-foreground"
                      >
                        <ChevronLeft className="h-4 w-4" strokeWidth={1.75} />
                      </button>
                      <button
                        type="button"
                        aria-label="Next photo"
                        onClick={() => {
                          const idx = selected.photos.findIndex(
                            (p) => p.id === activePhoto.id,
                          );
                          setActivePhoto(
                            selected.photos[(idx + 1) % selected.photos.length],
                          );
                        }}
                        className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-muted-foreground hover:bg-accent hover:text-foreground"
                      >
                        <ChevronRight className="h-4 w-4" strokeWidth={1.75} />
                      </button>
                    </>
                  )}
                  <button
                    type="button"
                    aria-label="Close photo viewer"
                    onClick={() => setActivePhoto(null)}
                    className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-muted-foreground hover:bg-accent hover:text-foreground"
                  >
                    <X className="h-4 w-4" strokeWidth={1.75} />
                  </button>
                </div>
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

      {/* Approve Confirm Dialog (lists open quality flags) */}
      <ConfirmDialog
        open={approveConfirmOpen}
        title={`Approve ${selected?.title ?? "listing"}?`}
        description={
          qualityFlags.length > 0
            ? `Open flags: ${qualityFlags.map((f) => f.label).join(" · ")}. Approval cannot be undone.`
            : "All automated checks look clean. Approval cannot be undone."
        }
        confirmLabel="Confirm approval"
        submitting={submitting}
        onConfirm={handleApprove}
        onCancel={() => setApproveConfirmOpen(false)}
      />

      {/* Keyboard Shortcut Help Modal */}
      {shortcutsOpen && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Keyboard shortcuts"
          className="fixed inset-0 z-50 flex items-center justify-center p-4"
        >
          <div
            className="fixed inset-0 bg-foreground/30"
            onClick={() => setShortcutsOpen(false)}
            aria-hidden="true"
          />
          <div className="shadow-float relative z-10 w-full max-w-sm rounded-[12px] border border-border bg-popover p-5 text-popover-foreground">
            <div className="mb-3 flex items-center justify-between">
              <h2 className="font-heading text-[16px] font-bold">
                Keyboard shortcuts
              </h2>
              <button
                type="button"
                aria-label="Close shortcuts"
                onClick={() => setShortcutsOpen(false)}
                className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-muted-foreground hover:bg-accent hover:text-foreground"
              >
                <X className="h-4 w-4" strokeWidth={1.75} />
              </button>
            </div>
            <dl className="space-y-2 text-[13px]">
              {[
                ["J / K", "Next / previous listing"],
                ["A", "Open approve dialog"],
                ["R", "Focus decision note"],
                ["← / →", "Previous / next photo in viewer"],
                ["?", "Toggle this help"],
                ["Ctrl K", "Open command palette"],
              ].map(([key, label]) => (
                <div
                  key={key}
                  className="flex items-center justify-between gap-4"
                >
                  <dt className="text-muted-foreground">{label}</dt>
                  <dd>
                    <kbd className="rounded border border-border bg-muted px-2 py-0.5 font-mono text-[12px] text-foreground">
                      {key}
                    </kbd>
                  </dd>
                </div>
              ))}
            </dl>
          </div>
        </div>
      )}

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
