export function EmptyState({
  variant,
  title,
  action,
}: {
  variant: "queue" | "bookings" | "reports";
  title?: string;
  action?: React.ReactNode;
}) {
  const defaultCopy =
    variant === "queue"
      ? "All caught up. New submissions will appear here."
      : variant === "bookings"
        ? "No bookings yet. They appear once a customer reserves an approved space."
        : "No open reports.";

  return (
    <div className="flex flex-col items-center justify-center rounded-xl border border-line bg-surface px-6 py-12 text-center">
      {variant === "queue" && (
        <svg
          xmlns="http://www.w3.org/2000/svg"
          viewBox="0 0 160 112"
          aria-hidden="true"
          className="mb-4 h-24 w-36"
        >
          <path
            d="M32 104V12H128V104"
            fill="none"
            stroke="var(--marking)"
            strokeWidth="5"
          />
          <circle cx="80" cy="56" r="24" fill="var(--success-bg)" />
          <path
            d="M69 57l8 8 15-17"
            fill="none"
            stroke="var(--success-fg)"
            strokeWidth="5"
            strokeLinecap="round"
            strokeLinejoin="round"
          />
        </svg>
      )}

      {variant === "bookings" && (
        <svg
          xmlns="http://www.w3.org/2000/svg"
          viewBox="0 0 160 112"
          aria-hidden="true"
          className="mb-4 h-24 w-36"
        >
          <path
            d="M32 104V12H128V104"
            fill="none"
            stroke="var(--marking)"
            strokeWidth="5"
          />
          <rect
            x="56"
            y="36"
            width="48"
            height="44"
            rx="8"
            fill="var(--blue-50)"
            stroke="var(--blue-600)"
            strokeWidth="3"
          />
          <path
            d="M56 50H104M68 30V42M92 30V42"
            stroke="var(--blue-600)"
            strokeWidth="3"
            strokeLinecap="round"
          />
        </svg>
      )}

      {variant === "reports" && (
        <svg
          xmlns="http://www.w3.org/2000/svg"
          viewBox="0 0 160 112"
          aria-hidden="true"
          className="mb-4 h-24 w-36"
        >
          <path
            d="M32 104V12H128V104"
            fill="none"
            stroke="var(--marking)"
            strokeWidth="5"
          />
          <path
            d="M80 28l26 10v17c0 17-11 27-26 33-15-6-26-16-26-33V38z"
            fill="var(--blue-50)"
            stroke="var(--blue-600)"
            strokeWidth="3"
            strokeLinejoin="round"
          />
          <path
            d="M69 57l8 8 15-17"
            fill="none"
            stroke="var(--blue-600)"
            strokeWidth="4"
            strokeLinecap="round"
            strokeLinejoin="round"
          />
        </svg>
      )}

      <p className="max-w-sm text-sm text-ink-700">{title ?? defaultCopy}</p>
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}
