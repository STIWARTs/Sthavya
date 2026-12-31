import { useEffect, useRef } from "react";
import { AlertCircle, CheckCircle2, Search, X } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";

export function GlobalSearchInput({
  value,
  onChange,
  onSubmit,
  placeholder = "Search listings, refs, or localities",
  ariaLabel = "Global search",
}: {
  value: string;
  onChange: (value: string) => void;
  onSubmit?: (value: string) => void;
  placeholder?: string;
  ariaLabel?: string;
}) {
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    function onKeyDown(e: KeyboardEvent) {
      if (e.key !== "/") return;
      const target = e.target as HTMLElement | null;
      const tag = target?.tagName?.toLowerCase();
      if (
        tag === "input" ||
        tag === "textarea" ||
        tag === "select" ||
        target?.isContentEditable
      ) {
        return;
      }
      e.preventDefault();
      inputRef.current?.focus();
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, []);

  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        onSubmit?.(value);
      }}
      className="ops-search relative w-full sm:w-[360px]"
    >
      <Search
        className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-ink-500"
        strokeWidth={1.75}
      />
      <input
        ref={inputRef}
        type="search"
        value={value}
        onChange={(e) => onChange(e.target.value)}
        placeholder={placeholder}
        aria-label={ariaLabel}
        className="ops-search-field h-9 w-full rounded-[8px] border border-control-border bg-surface pr-8 pl-9 text-sm text-ink-900 placeholder:text-ink-500"
      />
      <kbd
        aria-hidden="true"
        className="pointer-events-none absolute top-1/2 right-2.5 hidden -translate-y-1/2 rounded border border-line bg-ground px-1.5 py-0.5 font-mono text-[11px] text-ink-500 sm:inline-block"
      >
        /
      </kbd>
    </form>
  );
}

export function LoadingSkeleton({ rows = 4 }: { rows?: number }) {
  return (
    <div
      role="status"
      aria-label="Loading"
      className="divide-y divide-line rounded-xl border border-line bg-surface"
    >
      {Array.from({ length: rows }).map((_, i) => (
        <div key={i} className="flex items-center justify-between gap-4 px-5 py-4">
          <div className="flex items-center gap-3">
            <div className="h-9 w-14 animate-pulse rounded-[8px] bg-ground" />
            <div className="space-y-2">
              <div className="h-3.5 w-44 animate-pulse rounded bg-ground" />
              <div className="h-3 w-28 animate-pulse rounded bg-ground" />
            </div>
          </div>
          <div className="h-6 w-24 animate-pulse rounded-full bg-ground" />
        </div>
      ))}
    </div>
  );
}

export function ErrorState({
  message,
  onRetry,
}: {
  message: string;
  onRetry?: () => void;
}) {
  return (
    <div
      role="alert"
      className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-danger-fg/30 bg-danger-bg px-4 py-3 text-sm text-danger-fg"
    >
      <div className="flex items-center gap-2 font-medium">
        <AlertCircle className="h-4 w-4 shrink-0" strokeWidth={1.75} />
        <span>{message}</span>
      </div>
      {onRetry && (
        <button
          type="button"
          onClick={onRetry}
          className="inline-flex h-9 items-center rounded-[8px] border border-danger-fg bg-surface px-3 text-sm font-medium text-danger-fg hover:bg-danger-bg"
        >
          Try again
        </button>
      )}
    </div>
  );
}

export function Toast({
  message,
  onDismiss,
}: {
  message: string | null;
  onDismiss: () => void;
}) {
  useEffect(() => {
    if (!message) return;
    const timer = window.setTimeout(onDismiss, 4000);
    return () => window.clearTimeout(timer);
  }, [message, onDismiss]);

  return (
    <AnimatePresence>
      {message && (
        <motion.div
          role="status"
          initial={{ opacity: 0, y: 12 }}
          animate={{ opacity: 1, y: 0 }}
          exit={{ opacity: 0, y: 12 }}
          transition={{ duration: 0.15 }}
          className="shadow-float fixed right-6 bottom-6 z-50 flex items-center gap-2.5 rounded-[8px] border border-line bg-surface px-4 py-2.5 text-sm font-medium text-ink-900"
        >
          <CheckCircle2
            className="h-4 w-4 shrink-0 text-success-fg"
            strokeWidth={1.75}
          />
          <span>{message}</span>
          <button
            type="button"
            aria-label="Dismiss notification"
            onClick={onDismiss}
            className="ml-1 rounded p-1 text-ink-500 hover:bg-ground hover:text-ink-900"
          >
            <X className="h-3.5 w-3.5" strokeWidth={1.75} />
          </button>
        </motion.div>
      )}
    </AnimatePresence>
  );
}

export function ConfirmDialog({
  open,
  title,
  description,
  confirmLabel,
  submitting,
  onConfirm,
  onCancel,
}: {
  open: boolean;
  title: string;
  description: string;
  confirmLabel: string;
  submitting?: boolean;
  onConfirm: () => void;
  onCancel: () => void;
}) {
  useEffect(() => {
    if (!open) return;
    function onKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") onCancel();
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [open, onCancel]);

  return (
    <AnimatePresence>
      {open && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center p-4"
          role="dialog"
          aria-modal="true"
          aria-labelledby="confirm-dialog-title"
        >
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.14 }}
            className="fixed inset-0 bg-ink-900/35"
            onClick={onCancel}
          />
          <motion.div
            initial={{ opacity: 0, scale: 0.98 }}
            animate={{ opacity: 1, scale: 1 }}
            exit={{ opacity: 0, scale: 0.98 }}
            transition={{ duration: 0.14 }}
            className="shadow-float relative z-10 w-full max-w-md rounded-xl border border-line bg-surface p-6"
          >
            <h2
              id="confirm-dialog-title"
              className="font-heading text-[17px] font-semibold leading-6 text-ink-900"
            >
              {title}
            </h2>
            <p className="mt-2 text-sm text-ink-700">{description}</p>
            <div className="mt-6 flex justify-end gap-2">
              <button
                type="button"
                onClick={onCancel}
                className="inline-flex h-9 items-center rounded-[8px] border border-control-border bg-surface px-4 text-sm font-medium text-ink-900 hover:bg-ground"
              >
                Cancel
              </button>
              <button
                type="button"
                disabled={submitting}
                onClick={onConfirm}
                className="inline-flex h-9 items-center rounded-[8px] bg-danger-fg px-4 text-sm font-medium text-surface hover:opacity-90 disabled:opacity-50"
              >
                {confirmLabel}
              </button>
            </div>
          </motion.div>
        </div>
      )}
    </AnimatePresence>
  );
}

export function SideDrawer({
  open,
  title,
  onClose,
  children,
}: {
  open: boolean;
  title: string;
  onClose: () => void;
  children: React.ReactNode;
}) {
  useEffect(() => {
    if (!open) return;
    function onKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") onClose();
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [open, onClose]);

  return (
    <AnimatePresence>
      {open && (
        <div
          className="fixed inset-0 z-40 flex justify-end"
          role="dialog"
          aria-modal="true"
          aria-label={title}
        >
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.15 }}
            className="fixed inset-0 bg-ink-900/20"
            onClick={onClose}
          />
          <motion.aside
            initial={{ x: "100%" }}
            animate={{ x: 0 }}
            exit={{ x: "100%" }}
            transition={{ duration: 0.16, ease: "easeOut" }}
            className="shadow-float relative z-10 flex h-full w-full max-w-[480px] flex-col border-l border-line bg-surface"
          >
            <div className="flex items-center justify-between gap-3 border-b border-line px-6 py-4">
              <h2 className="truncate font-heading text-[17px] font-semibold leading-6 text-ink-900">
                {title}
              </h2>
              <button
                type="button"
                aria-label="Close drawer"
                onClick={onClose}
                className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-ink-500 hover:bg-ground hover:text-ink-900"
              >
                <X className="h-4 w-4" strokeWidth={1.75} />
              </button>
            </div>
            <div className="flex-1 overflow-y-auto p-6">{children}</div>
          </motion.aside>
        </div>
      )}
    </AnimatePresence>
  );
}
