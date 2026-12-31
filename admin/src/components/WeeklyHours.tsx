import { Clock } from "lucide-react";
import type { ListingHour } from "../types";

const WEEKDAYS = [
  { weekday: 1, label: "Mon" },
  { weekday: 2, label: "Tue" },
  { weekday: 3, label: "Wed" },
  { weekday: 4, label: "Thu" },
  { weekday: 5, label: "Fri" },
  { weekday: 6, label: "Sat" },
  { weekday: 7, label: "Sun" },
];

function timeToMinutes(hhmm: string): number {
  const [h, m] = hhmm.split(":").map((part) => Number.parseInt(part, 10));
  if (Number.isNaN(h) || Number.isNaN(m)) return 0;
  return Math.max(0, Math.min(1440, h * 60 + m));
}

export function WeeklyHours({ hours }: { hours: ListingHour[] }) {
  const byDay = new Map<number, ListingHour[]>();
  for (const h of hours) {
    const list = byDay.get(h.weekday) ?? [];
    list.push(h);
    byDay.set(h.weekday, list);
  }

  return (
    <div className="ops-evidence-panel rounded-xl border border-line bg-surface p-4">
      <div className="mb-3 flex items-center justify-between gap-2">
        <div className="flex items-center gap-1.5 text-[13px] font-medium text-ink-700">
          <Clock className="h-4 w-4 text-ink-500" strokeWidth={1.75} />
          Weekly hours
        </div>
        <span className="text-xs font-medium text-ink-500">IST</span>
      </div>

      <div className="space-y-2">
        {WEEKDAYS.map(({ weekday, label }) => {
          const slots = byDay.get(weekday) ?? [];
          return (
            <div
              key={weekday}
              className="grid grid-cols-[36px_minmax(0,1fr)_110px] items-center gap-3 text-xs"
            >
              <span className="font-medium text-ink-700">{label}</span>
              <div
                className="relative h-2.5 w-full overflow-hidden rounded-full bg-ground"
                aria-hidden="true"
              >
                {slots.map((slot, idx) => {
                  const start = timeToMinutes(slot.opens_at);
                  const end = timeToMinutes(slot.closes_at);
                  const leftPct = (start / 1440) * 100;
                  const widthPct = Math.max(2, ((end - start) / 1440) * 100);
                  return (
                    <div
                      key={`${weekday}-${idx}`}
                      className="absolute top-0 bottom-0 rounded-full bg-blue-600"
                      style={{
                        left: `${leftPct}%`,
                        width: `${widthPct}%`,
                      }}
                    />
                  );
                })}
              </div>
              <span className="text-right text-ink-700 tabular-nums">
                {slots.length > 0
                  ? slots.map((s) => `${s.opens_at}–${s.closes_at}`).join(", ")
                  : "Closed"}
              </span>
            </div>
          );
        })}
      </div>
    </div>
  );
}
