import { CalendarDays } from "lucide-react";

const demoBookings = [
  {
    id: "bbff20e3-410c-4d93-9b42-43e16fa10b41",
    listing: "DEMO Covered Bay — Civil Lines",
    vehicle: "SEDAN",
    amount: "₹60",
    status: "CONFIRMED",
  },
];

export function BookingsPage() {
  return (
    <div className="flex flex-1 flex-col gap-6">
      <div>
        <h1 className="font-heading text-2xl font-bold text-ink">Bookings</h1>
        <p className="text-sm text-ink-secondary">
          Read-only view of synthetic DEMO reservations (no payment collected).
        </p>
      </div>
      <div className="space-y-4">
        {demoBookings.map((b) => (
          <div
            key={b.id}
            className="spatial-tile flex flex-wrap items-center justify-between gap-4 rounded-[26px] p-7"
          >
            <div>
              <div className="flex items-center gap-2">
                <CalendarDays className="h-4 w-4 text-primary" />
                <span className="font-heading text-lg font-bold text-ink">
                  {b.listing}
                </span>
              </div>
              <div className="mt-1 text-xs text-ink-muted tabular-nums">
                Ref: {b.id} · {b.vehicle}
              </div>
            </div>
            <div className="flex items-center gap-3">
              <span className="rounded-full border border-success-border bg-success-soft px-3 py-1 text-xs font-semibold text-success">
                {b.status}
              </span>
              <span className="font-heading text-xl font-bold text-primary tabular-nums">
                {b.amount}
              </span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
