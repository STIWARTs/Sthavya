import { useMemo, useState } from "react";
import { CheckCircle2, Search } from "lucide-react";
import type { DemoReport } from "../types";
import { EmptyState } from "./EmptyState";
import { PageHeader } from "./shell/PageHeader";
import { StatusBadge } from "./StatusBadge";

export function ReportsPage({
  reports,
  onResolveReport,
  initialSelectedId = null,
  onNotify,
}: {
  reports: DemoReport[];
  onResolveReport: (id: string, note: string) => void;
  initialSelectedId?: string | null;
  onNotify?: (message: string) => void;
}) {
  const [query, setQuery] = useState("");
  const [selectedId, setSelectedId] = useState<string | null>(
    () => initialSelectedId ?? reports.find((r) => r.status === "OPEN")?.id ?? reports[0]?.id ?? null,
  );
  const [note, setNote] = useState("");
  const [noteError, setNoteError] = useState<string | null>(null);

  // Open first
  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    const list = q
      ? reports.filter(
          (r) =>
            r.listing_title.toLowerCase().includes(q) ||
            r.reason.toLowerCase().includes(q) ||
            r.id.toLowerCase().includes(q),
        )
      : reports;

    return [...list].sort((a, b) => {
      if (a.status === b.status) return 0;
      return a.status === "OPEN" ? -1 : 1;
    });
  }, [reports, query]);

  const selected =
    filtered.find((r) => r.id === selectedId) ?? filtered[0] ?? null;

  function handleResolve(id: string) {
    const trimmed = note.trim();
    if (!trimmed) {
      setNoteError("Enter a resolution note before resolving.");
      return;
    }
    setNoteError(null);
    onResolveReport(id, trimmed);
    setNote("");
    onNotify?.("Report resolved");
  }

  return (
    <div className="flex w-full flex-col gap-4">
      <PageHeader title="Reports" />
      {filtered.length === 0 && !query.trim() ? (
        <EmptyState variant="reports" title="No open reports." />
      ) : (
        <div className="grid min-h-[calc(100vh-140px)] grid-cols-1 overflow-hidden rounded-[12px] border border-border bg-card lg:grid-cols-[340px_minmax(0,1fr)]">
          {/* Left: searchable report list */}
          <section
            aria-label="Reports list"
            className="flex flex-col border-b border-border lg:border-r lg:border-b-0"
          >
            <div className="border-b border-border p-3">
              <div className="relative">
                <Search
                  className="pointer-events-none absolute top-1/2 left-2.5 h-4 w-4 -translate-y-1/2 text-muted-foreground"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <input
                  type="search"
                  value={query}
                  onChange={(e) => setQuery(e.target.value)}
                  placeholder="Search reports..."
                  aria-label="Search reports"
                  className="h-9 w-full rounded-[8px] border border-input bg-background pr-3 pl-8 text-[13px] text-foreground placeholder:text-muted-foreground focus:border-ring focus:outline-none"
                />
              </div>
              <p className="mt-2 text-[12px] text-muted-foreground tabular-nums">
                {filtered.length} {filtered.length === 1 ? "report" : "reports"}
              </p>
            </div>

            {filtered.length === 0 ? (
              <p className="p-6 text-center text-[13px] text-muted-foreground">
                No reports match this search.
              </p>
            ) : (
              <div className="divide-y divide-border overflow-y-auto">
                {filtered.map((report) => {
                  const isSelected = selected?.id === report.id;
                  return (
                    <button
                      key={report.id}
                      type="button"
                      aria-current={isSelected ? "true" : undefined}
                      onClick={() => {
                        setSelectedId(report.id);
                        setNote("");
                        setNoteError(null);
                      }}
                      className={`flex w-full flex-col gap-1.5 px-4 py-3 text-left transition-colors ${
                        isSelected
                          ? "bg-primary-soft/60"
                          : "hover:bg-accent"
                      }`}
                    >
                      <div className="flex items-center justify-between gap-2">
                        <StatusBadge status={report.status} />
                        <span className="font-mono text-[12px] text-muted-foreground">
                          {report.id}
                        </span>
                      </div>
                      <span className="truncate text-[14px] font-semibold text-foreground">
                        {report.listing_title}
                      </span>
                      <span className="line-clamp-2 text-[12px] text-muted-foreground">
                        {report.reason}
                      </span>
                    </button>
                  );
                })}
              </div>
            )}
          </section>

          {/* Right: report detail and resolution action */}
          <div className="p-5 sm:p-6">
            {!selected ? (
              <p className="text-sm text-muted-foreground">
                Select a report to view details.
              </p>
            ) : (
              <div className="max-w-2xl space-y-5">
                <div className="flex flex-wrap items-center justify-between gap-2 border-b border-border pb-4">
                  <div>
                    <div className="flex items-center gap-2">
                      <StatusBadge status={selected.status} />
                      <span className="rounded-full bg-neutral-bg px-2 py-0.5 text-[12px] text-neutral">
                        Demo data
                      </span>
                    </div>
                    <h2 className="mt-2 font-heading text-[20px] font-bold text-foreground">
                      {selected.listing_title}
                    </h2>
                  </div>
                  <span className="font-mono text-[12px] text-muted-foreground">
                    {selected.id}
                  </span>
                </div>

                <div>
                  <h3 className="text-[13px] font-semibold text-foreground">
                    Report summary
                  </h3>
                  <p className="mt-1.5 text-sm leading-relaxed text-muted-foreground">
                    {selected.reason}
                  </p>
                </div>

                {selected.status === "RESOLVED" ? (
                  <div className="flex items-start gap-2.5 rounded-[10px] bg-success-bg p-3.5 text-sm text-success">
                    <CheckCircle2
                      className="mt-0.5 h-4 w-4 shrink-0"
                      strokeWidth={1.75}
                    />
                    <div>
                      <div className="font-semibold">Resolved</div>
                      <div className="mt-0.5">{selected.resolution_note}</div>
                    </div>
                  </div>
                ) : (
                  <div className="space-y-3 border-t border-border pt-4">
                    <div>
                      <label
                        htmlFor="report-resolution-note"
                        className="mb-1.5 block text-[13px] font-semibold text-foreground"
                      >
                        Resolution note
                      </label>
                      <textarea
                        id="report-resolution-note"
                        rows={3}
                        value={note}
                        onChange={(e) => {
                          setNote(e.target.value);
                          if (noteError) setNoteError(null);
                        }}
                        placeholder="Enter resolution note"
                        className="w-full resize-none rounded-[8px] border border-input bg-background p-3 text-sm text-foreground placeholder:text-muted-foreground focus:border-ring focus:outline-none"
                      />
                      {noteError && (
                        <p className="mt-1 text-[12px] font-medium text-danger">
                          {noteError}
                        </p>
                      )}
                    </div>
                    <button
                      type="button"
                      onClick={() => handleResolve(selected.id)}
                      className="inline-flex h-10 items-center rounded-[8px] bg-primary px-4 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary-hover"
                    >
                      Resolve report
                    </button>
                  </div>
                )}
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
