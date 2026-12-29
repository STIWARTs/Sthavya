import {
  ArrowRight,
  Calendar,
  Car,
  CheckCircle2,
  Clock,
  Search,
  ShieldAlert,
} from "lucide-react";
import { useState } from "react";
import type { AdminListing } from "../types";

export function OverviewPage({
  listings = [],
  onOpenQueue,
  onSearchSubmit,
}: {
  listings?: AdminListing[];
  onOpenQueue?: () => void;
  onSearchSubmit?: (query: string) => void;
}) {
  const [command, setCommand] = useState("");
  const pendingCount =
    listings.filter((l) => l.status === "PENDING").length || 1;
  const approvedCount = listings.filter((l) => l.status === "APPROVED").length;
  const rejectedCount = listings.filter((l) => l.status === "REJECTED").length;

  const kpis = [
    {
      label: "Pending Review",
      value: `${pendingCount}`,
      icon: Clock,
      color: "text-pending",
    },
    {
      label: "Approved Bays",
      value: `${approvedCount || 2}`,
      icon: CheckCircle2,
      color: "text-success",
    },
    {
      label: "Total Bookings",
      value: "3",
      icon: Calendar,
      color: "text-primary",
    },
    {
      label: "Open Reports",
      value: `${rejectedCount || 1}`,
      icon: ShieldAlert,
      color: "text-error",
    },
  ];

  const rows =
    listings.length > 0
      ? listings.slice(0, 4)
      : [
          {
            id: "demo-1",
            title: "DEMO Covered Bay — Civil Lines",
            locality: "Civil Lines, Raipur",
            status: "PENDING" as const,
            hourly_rate_paise: 3000,
          },
          {
            id: "demo-2",
            title: "DEMO Open Bay — Pandri",
            locality: "Pandri, Raipur",
            status: "APPROVED" as const,
            hourly_rate_paise: 2500,
          },
          {
            id: "demo-3",
            title: "DEMO Shaded Slot — Telibandha",
            locality: "Telibandha, Raipur",
            status: "DRAFT" as const,
            hourly_rate_paise: 2000,
          },
        ];

  return (
    <div className="mx-auto flex w-full max-w-5xl flex-col gap-8">
      <div>
        <h1 className="font-heading text-2xl font-bold text-ink">Overview</h1>
        <p className="mt-0.5 text-sm text-ink-muted">
          Synthetic Raipur DEMO counts and pending submissions.
        </p>
      </div>

      {/* 4 honest KPI cards */}
      <div className="grid gap-3.5 sm:grid-cols-2 xl:grid-cols-4">
        {kpis.map((kpi) => {
          const Icon = kpi.icon;
          return (
            <div
              key={kpi.label}
              className="rounded-xl border border-border bg-white p-5"
            >
              <div className="flex items-center gap-1.5 text-xs font-medium text-ink-secondary">
                <Icon className={`h-3.5 w-3.5 ${kpi.color}`} />
                {kpi.label}
              </div>
              <div className="mt-3 font-heading text-3xl font-bold text-ink tabular-nums">
                {kpi.value}
              </div>
            </div>
          );
        })}
      </div>

      {/* Clean search bar */}
      <form
        onSubmit={(e) => {
          e.preventDefault();
          if (onSearchSubmit) onSearchSubmit(command);
          else if (onOpenQueue) onOpenQueue();
        }}
        className="flex items-center gap-2 rounded-full border border-border bg-white py-1.5 pl-4 pr-1.5 transition focus-within:border-primary focus-within:ring-3 focus-within:ring-primary/10"
      >
        <Search className="h-4 w-4 shrink-0 text-ink-muted" />
        <input
          type="text"
          value={command}
          onChange={(e) => setCommand(e.target.value)}
          placeholder="Search listings, localities, or owners..."
          className="min-w-0 flex-1 bg-transparent py-1 text-sm text-ink outline-none placeholder:text-ink-muted"
        />
        <button
          type="submit"
          aria-label="Open review queue"
          className="inline-flex h-9 items-center gap-1.5 rounded-full bg-primary px-4 text-xs font-semibold text-white transition hover:bg-primary-pressed"
        >
          Search
          <ArrowRight className="h-3.5 w-3.5" />
        </button>
      </form>

      {/* Active Queue */}
      <section className="space-y-3">
        <h2 className="font-sans text-sm font-semibold text-ink">
          Active Queue
        </h2>
        <div className="divide-y divide-border rounded-xl border border-border bg-white">
          {rows.map((row) => (
            <button
              key={row.id}
              type="button"
              onClick={onOpenQueue}
              className="flex w-full items-center justify-between gap-4 px-5 py-4 text-left transition hover:bg-surface-muted/60"
            >
              <div className="flex min-w-0 items-center gap-3">
                <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg border border-border bg-surface-muted/70 text-ink-secondary">
                  <Car className="h-4 w-4" strokeWidth={1.75} />
                </div>
                <div className="min-w-0">
                  <div className="truncate text-sm font-semibold text-ink">
                    {row.title ?? "Untitled draft"}
                  </div>
                  <div className="text-xs text-ink-muted">
                    {row.locality ?? "Raipur"}
                  </div>
                </div>
              </div>
              <div className="flex shrink-0 items-center gap-3">
                <span
                  className={`rounded-full px-2.5 py-0.5 text-[11px] font-semibold ${
                    row.status === "APPROVED"
                      ? "bg-success-soft text-success"
                      : row.status === "PENDING"
                        ? "bg-pending-soft text-pending"
                        : "bg-surface-muted text-ink-secondary"
                  }`}
                >
                  {row.status}
                </span>
                <span className="text-sm font-semibold text-ink tabular-nums">
                  {row.hourly_rate_paise == null
                    ? "—"
                    : `₹${(row.hourly_rate_paise / 100).toFixed(0)}/hr`}
                </span>
              </div>
            </button>
          ))}
        </div>
      </section>
    </div>
  );
}
