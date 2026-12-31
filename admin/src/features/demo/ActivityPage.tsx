import { useState } from "react";
import { Activity, BadgeCheck, IndianRupee } from "lucide-react";
import { PageHeader } from "../../components/shell/PageHeader";
import { formatMoney } from "../../utils/format";

interface DemoActivityEntry {
  id: string;
  actor: string;
  action: string;
  target: string;
  when: string;
}

const INITIAL_DEMO_ACTIVITY: DemoActivityEntry[] = [
  {
    id: "act-1",
    actor: "Operator A (demo)",
    action: "Requested clearer photos",
    target: "DEMO Covered Bay — Civil Lines",
    when: "Today, 10:15 am",
  },
  {
    id: "act-2",
    actor: "Operator B (demo)",
    action: "Verified bay dimensions",
    target: "DEMO Covered Bay — Civil Lines",
    when: "Yesterday, 4:40 pm",
  },
];

const DEMO_GMV_PAISE = 1250000; // ₹12,500 illustrative demo volume
const COMMISSION_RATE = 0.15;

export function ActivityPage({
  onNotify,
}: {
  onNotify?: (message: string) => void;
}) {
  const [entries, setEntries] = useState<DemoActivityEntry[]>(
    INITIAL_DEMO_ACTIVITY,
  );
  const [note, setNote] = useState("");
  const projectedCommission = Math.round(DEMO_GMV_PAISE * COMMISSION_RATE);

  function addDemoNote() {
    const trimmed = note.trim();
    if (!trimmed) return;
    setEntries((prev) => [
      {
        id: `act-${Date.now()}`,
        actor: "You (demo)",
        action: trimmed,
        target: "Local session only",
        when: "Just now",
      },
      ...prev,
    ]);
    setNote("");
    onNotify?.("Demo only, not saved");
  }

  return (
    <div className="space-y-5">
      <PageHeader title="Activity" />
      {/* Explicit Demo Data banner */}
      <div className="flex flex-wrap items-center justify-between gap-2 rounded-[10px] border border-border bg-warning-bg px-4 py-2.5 text-[13px] text-warning">
        <span className="font-medium">
          Demo data — these features require backend endpoints and are not saved
          to the server.
        </span>
        <span className="rounded-full bg-card px-2.5 py-0.5 text-[12px] font-semibold text-foreground">
          Demo data
        </span>
      </div>

      {/* Illustration cards (separate from real totals) */}
      <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
        <section className="rounded-[12px] border border-border bg-card p-4">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2 text-[13px] font-semibold text-foreground">
              <IndianRupee
                className="h-4 w-4 text-primary"
                strokeWidth={1.75}
              />
              Projected commission (15%)
            </div>
            <span className="rounded-full bg-neutral-bg px-2 py-0.5 text-[12px] font-medium text-neutral">
              Illustration
            </span>
          </div>
          <p className="mt-2 font-heading text-[28px] font-bold text-foreground tabular-nums">
            {formatMoney(projectedCommission)}
          </p>
          <p className="mt-1 text-[12px] text-muted-foreground tabular-nums">
            Based on {formatMoney(DEMO_GMV_PAISE)} illustrative demo booking
            volume. Not mixed into live totals.
          </p>
        </section>

        <section className="rounded-[12px] border border-border bg-card p-4">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2 text-[13px] font-semibold text-foreground">
              <BadgeCheck
                className="h-4 w-4 text-primary"
                strokeWidth={1.75}
              />
              Owner verification status
            </div>
            <span className="rounded-full bg-neutral-bg px-2 py-0.5 text-[12px] font-medium text-neutral">
              Demo data
            </span>
          </div>
          <p className="mt-2 text-sm text-muted-foreground">
            Verification badges, report assignees, and internal operator notes
            will connect here once backend fields exist.
          </p>
        </section>
      </div>

      {/* Demo activity log */}
      <section className="overflow-hidden rounded-[12px] border border-border bg-card">
        <div className="flex items-center justify-between border-b border-border px-4 py-3">
          <div className="flex items-center gap-2">
            <Activity className="h-4 w-4 text-primary" strokeWidth={1.75} />
            <h2 className="text-[16px] font-semibold text-foreground">
              Activity log
            </h2>
          </div>
          <span className="rounded-full bg-neutral-bg px-2 py-0.5 text-[12px] font-medium text-neutral">
            Demo data
          </span>
        </div>

        <div className="flex flex-wrap gap-2 border-b border-border p-4">
          <input
            type="text"
            value={note}
            onChange={(e) => setNote(e.target.value)}
            placeholder="Add an internal note (demo only, not saved)..."
            aria-label="Add demo activity note"
            className="h-9 min-w-[240px] flex-1 rounded-[8px] border border-input bg-background px-3 text-[13px] text-foreground placeholder:text-muted-foreground focus:border-ring focus:outline-none"
          />
          <button
            type="button"
            onClick={addDemoNote}
            className="inline-flex h-9 items-center rounded-[8px] bg-primary px-3.5 text-[13px] font-medium text-primary-foreground transition-colors hover:bg-primary-hover"
          >
            Log note
          </button>
        </div>

        <ul className="divide-y divide-border">
          {entries.map((entry) => (
            <li
              key={entry.id}
              className="flex flex-wrap items-center justify-between gap-2 px-4 py-3 text-[13px]"
            >
              <div>
                <span className="font-semibold text-foreground">
                  {entry.actor}
                </span>{" "}
                <span className="text-muted-foreground">· {entry.action}</span>
                <p className="text-[12px] text-muted-foreground">
                  {entry.target}
                </p>
              </div>
              <span className="text-[12px] text-muted-foreground tabular-nums">
                {entry.when}
              </span>
            </li>
          ))}
        </ul>
      </section>
    </div>
  );
}
