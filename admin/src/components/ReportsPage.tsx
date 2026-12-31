import { useMemo, useState } from "react";
import { CheckCircle2 } from "lucide-react";
import type { DemoReport } from "../types";
import { EmptyState } from "./EmptyState";
import { GlobalSearchInput, SideDrawer } from "./FeedbackStates";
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
    initialSelectedId,
  );
  const [note, setNote] = useState("");
  const [noteError, setNoteError] = useState<string | null>(null);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return reports;
    return reports.filter(
      (r) =>
        r.listing_title.toLowerCase().includes(q) ||
        r.reason.toLowerCase().includes(q) ||
        r.id.toLowerCase().includes(q),
    );
  }, [reports, query]);

  const selected = reports.find((r) => r.id === selectedId) ?? null;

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
    <div className="ops-page reports-page mx-auto flex w-full max-w-[1440px] flex-col gap-6">
      <header className="ops-page-header flex flex-wrap items-center justify-between gap-4">
        <div>
          <p className="mb-1 text-[12px] font-semibold text-route">
            Operator follow-up
          </p>
          <h1 className="font-heading text-2xl font-bold leading-8 text-ink-900">
            Reports
          </h1>
          <p className="mt-1 text-sm text-ink-700">
            Review listing reports and record operator resolution notes.
          </p>
        </div>
        <GlobalSearchInput
          value={query}
          onChange={setQuery}
          placeholder="Search reports by listing or summary"
          ariaLabel="Search reports"
        />
      </header>

      {filtered.length === 0 ? (
        <EmptyState
          variant="reports"
          title={
            query.trim()
              ? "No reports match this search."
              : "No open reports."
          }
        />
      ) : (
        <div className="ops-table-wrap">
          <table className="ops-table min-w-[600px]">
            <thead className="sticky top-0 border-b border-line bg-surface">
              <tr className="text-[13px] font-medium leading-[18px] text-ink-700">
                <th className="px-4 py-3 font-medium">Listing or booking</th>
                <th className="px-4 py-3 font-medium">Description</th>
                <th className="px-4 py-3 font-medium">Status</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-line text-sm text-ink-900">
              {filtered.map((report) => {
                const isSelected = selected?.id === report.id;
                return (
                  <tr
                    key={report.id}
                    tabIndex={0}
                    onClick={() => {
                      setSelectedId(report.id);
                      setNote("");
                      setNoteError(null);
                    }}
                    onKeyDown={(e) => {
                      if (e.key === "Enter" || e.key === " ") {
                        e.preventDefault();
                        setSelectedId(report.id);
                        setNote("");
                        setNoteError(null);
                      }
                    }}
                    className={`h-[52px] cursor-pointer transition ${
                      isSelected ? "is-selected" : ""
                    }`}
                  >
                    <td className="px-4 py-2 font-medium text-ink-900">
                      {report.listing_title}
                    </td>
                    <td className="px-4 py-2 text-ink-700">{report.reason}</td>
                    <td className="px-4 py-2">
                      <StatusBadge status={report.status} />
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}

      <SideDrawer
        open={selected !== null}
        title={selected ? selected.listing_title : "Report"}
        onClose={() => setSelectedId(null)}
      >
        {selected && (
          <div className="space-y-6 text-sm">
            <div>
              <StatusBadge status={selected.status} />
              <p className="mt-3 text-sm leading-5 text-ink-900">
                {selected.reason}
              </p>
            </div>

            {selected.status === "RESOLVED" ? (
              <div className="flex items-start gap-2 rounded-[8px] bg-success-bg p-3.5 text-sm text-success-fg">
                <CheckCircle2
                  className="mt-0.5 h-4 w-4 shrink-0"
                  strokeWidth={1.75}
                />
                <div>
                  <div className="font-medium">Resolved</div>
                  <div className="mt-0.5">{selected.resolution_note}</div>
                </div>
              </div>
            ) : (
              <div className="space-y-3 border-t border-line pt-4">
                <div>
                  <label
                    htmlFor="report-resolution-note"
                    className="mb-1.5 block text-[13px] font-medium text-ink-700"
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
                    className="w-full resize-none rounded-[8px] border border-control-border bg-surface p-3 text-sm text-ink-900 placeholder:text-ink-500"
                  />
                  {noteError && (
                    <p className="mt-1 text-xs font-medium text-danger-fg">
                      {noteError}
                    </p>
                  )}
                </div>
                <button
                  type="button"
                  onClick={() => handleResolve(selected.id)}
                  className="inline-flex h-9 items-center rounded-[8px] bg-blue-600 px-4 text-sm font-medium text-surface transition hover:bg-blue-700"
                >
                  Resolve report
                </button>
              </div>
            )}
          </div>
        )}
      </SideDrawer>
    </div>
  );
}
