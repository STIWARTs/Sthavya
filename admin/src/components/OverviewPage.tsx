export interface AdminOverview {
  accounts_total: number;
  listings_pending: number;
  listings_approved: number;
  bookings_total: number;
  bookings_cancelled: number;
  reports_open: number;
}

const demoOverview: AdminOverview = {
  accounts_total: 4,
  listings_pending: 1,
  listings_approved: 2,
  bookings_total: 3,
  bookings_cancelled: 0,
  reports_open: 1,
};

export function OverviewPage({
  data = demoOverview,
}: {
  data?: AdminOverview;
}) {
  const cards = [
    { label: "Total accounts", value: data.accounts_total, tone: "text-ink" },
    {
      label: "Pending review",
      value: data.listings_pending,
      tone: "text-pending",
    },
    {
      label: "Approved bays",
      value: data.listings_approved,
      tone: "text-success",
    },
    { label: "Total bookings", value: data.bookings_total, tone: "text-primary" },
    {
      label: "Cancelled bookings",
      value: data.bookings_cancelled,
      tone: "text-ink-secondary",
    },
    { label: "Open reports", value: data.reports_open, tone: "text-error" },
  ];

  return (
    <div className="flex flex-1 flex-col gap-6">
      <div>
        <h1 className="font-heading text-2xl font-bold text-ink">Overview</h1>
        <p className="text-sm text-ink-secondary">
          Live counts for synthetic DEMO accounts, listings, bookings, and
          reports.
        </p>
      </div>
      <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
        {cards.map((card) => (
          <div
            key={card.label}
            className="spatial-tile rounded-[26px] p-7"
          >
            <div className="text-xs font-semibold uppercase tracking-wide text-ink-muted">
              {card.label}
            </div>
            <div
              className={`mt-3 font-heading text-4xl font-bold tabular-nums ${card.tone}`}
            >
              {card.value}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
