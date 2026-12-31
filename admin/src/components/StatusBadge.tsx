import {
  CarFront,
  CircleCheck,
  CirclePause,
  CircleX,
  Clock,
  PencilLine,
  Timer,
} from "lucide-react";
import type { BookingStatus, ListingStatus, ReportStatus } from "../types";

type AnyStatus = ListingStatus | BookingStatus | ReportStatus;

const statusConfig: Record<
  AnyStatus,
  { label: string; styleClass: string; icon: typeof Clock }
> = {
  DRAFT: {
    label: "Draft",
    styleClass: "bg-neutral-bg text-neutral-fg",
    icon: PencilLine,
  },
  PENDING: {
    label: "Pending review",
    styleClass: "bg-pending-bg text-pending-fg",
    icon: Clock,
  },
  APPROVED: {
    label: "Approved",
    styleClass: "bg-success-bg text-success-fg",
    icon: CircleCheck,
  },
  REJECTED: {
    label: "Rejected",
    styleClass: "bg-danger-bg text-danger-fg",
    icon: CircleX,
  },
  SUSPENDED: {
    label: "Suspended",
    styleClass: "bg-suspended-bg text-suspended-fg",
    icon: CirclePause,
  },
  CONFIRMED: {
    label: "Confirmed",
    styleClass: "bg-success-bg text-success-fg",
    icon: CircleCheck,
  },
  CHECKED_IN: {
    label: "Checked in",
    styleClass: "bg-blue-50 text-blue-600",
    icon: CarFront,
  },
  OVERTIME: {
    label: "Overtime",
    styleClass: "bg-marking text-ink-900",
    icon: Timer,
  },
  COMPLETED: {
    label: "Completed",
    styleClass: "bg-neutral-bg text-neutral-fg",
    icon: CircleCheck,
  },
  CANCELLED: {
    label: "Cancelled",
    styleClass: "bg-neutral-bg text-neutral-fg",
    icon: CircleX,
  },
  OPEN: {
    label: "Open",
    styleClass: "bg-pending-bg text-pending-fg",
    icon: Clock,
  },
  RESOLVED: {
    label: "Resolved",
    styleClass: "bg-success-bg text-success-fg",
    icon: CircleCheck,
  },
};

export function StatusBadge({ status }: { status: AnyStatus }) {
  const cfg = statusConfig[status];
  const Icon = cfg.icon;
  return (
    <span
      className={`inline-flex h-6 shrink-0 items-center gap-1.5 rounded-full px-2.5 text-xs font-semibold whitespace-nowrap ${cfg.styleClass}`}
    >
      <Icon className="h-3.5 w-3.5 shrink-0" strokeWidth={1.75} />
      {cfg.label}
    </span>
  );
}
