import { useState } from "react";
import { CheckCircle2, Flag } from "lucide-react";

interface DemoReport {
  id: string;
  listing_title: string;
  reason: string;
  status: "OPEN" | "RESOLVED";
  resolution_note?: string;
}

const initialReports: DemoReport[] = [
  {
    id: "rep-1",
    listing_title: "DEMO Covered Bay — Civil Lines",
    reason: "Opening hours need verification before peak weekend.",
    status: "OPEN",
  },
];

export function ReportsPage() {
  const [reports, setReports] = useState<DemoReport[]>(initialReports);
  const [note, setNote] = useState("");
  const [error, setError] = useState<string | null>(null);

  function resolve(id: string) {
    if (!note.trim()) {
      setError("Enter a resolution note before resolving.");
      return;
    }
    setError(null);
    setReports((prev) =>
      prev.map((r) =>
        r.id === id
          ? { ...r, status: "RESOLVED", resolution_note: note.trim() }
          : r,
      ),
    );
    setNote("");
  }

  return (
    <div className="mx-auto flex w-full max-w-5xl flex-col gap-5">
      <div>
        <h1 className="font-heading text-xl font-bold text-ink">Reports</h1>
        <p className="mt-0.5 text-xs text-ink-secondary">
          Review listing reports and record operator resolution notes.
        </p>
      </div>

      {error && (
        <div
          role="alert"
          className="rounded-xl border border-error-border bg-error-soft px-4 py-2.5 text-sm font-medium text-error"
        >
          {error}
        </div>
      )}

      <div className="space-y-3">
        {reports.map((report) => (
          <div key={report.id} className="rounded-xl border border-border bg-white p-5">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div className="flex items-center gap-2">
                <Flag className="h-4 w-4 text-ink-secondary" strokeWidth={1.75} />
                <span className="font-sans text-sm font-semibold text-ink">
                  {report.listing_title}
                </span>
              </div>
              <span
                className={`rounded-full border px-2.5 py-0.5 text-[11px] font-semibold ${
                  report.status === "RESOLVED"
                    ? "border-success-border bg-success-soft text-success"
                    : "border-pending-border bg-pending-soft text-pending"
                }`}
              >
                {report.status}
              </span>
            </div>
            <p className="mt-2 text-sm text-ink-secondary">{report.reason}</p>

            {report.status === "RESOLVED" ? (
              <div className="mt-4 flex items-center gap-2 rounded-lg bg-success-soft px-3.5 py-2.5 text-xs font-medium text-success">
                <CheckCircle2 className="h-4 w-4" strokeWidth={1.75} />
                Resolved: {report.resolution_note}
              </div>
            ) : (
              <div className="mt-4 flex flex-col gap-2.5 sm:flex-row">
                <input
                  type="text"
                  value={note}
                  onChange={(e) => setNote(e.target.value)}
                  placeholder="Enter resolution note..."
                  className="flex-1 rounded-lg border border-border bg-white px-3.5 py-2 text-sm text-ink outline-none focus:border-primary focus:ring-2 focus:ring-primary/15"
                />
                <button
                  type="button"
                  onClick={() => resolve(report.id)}
                  className="rounded-lg bg-primary px-4 py-2 text-sm font-semibold text-white transition hover:bg-primary-pressed"
                >
                  Resolve report
                </button>
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}
