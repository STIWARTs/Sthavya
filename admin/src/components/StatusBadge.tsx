import {
  AlertCircle,
  CheckCircle2,
  Clock,
  FileEdit,
  ShieldAlert,
} from "lucide-react";
import type { ListingStatus } from "../types";

const statusConfig: Record<
  ListingStatus,
  { label: string; className: string; icon: typeof Clock }
> = {
  APPROVED: {
    label: "Approved",
    className: "bg-success-soft text-success border-success-border",
    icon: CheckCircle2,
  },
  PENDING: {
    label: "Pending review",
    className: "bg-pending-soft text-pending border-pending-border",
    icon: Clock,
  },
  REJECTED: {
    label: "Rejected",
    className: "bg-error-soft text-error border-error-border",
    icon: AlertCircle,
  },
  SUSPENDED: {
    label: "Suspended",
    className: "bg-error-soft text-error border-error-border",
    icon: ShieldAlert,
  },
  DRAFT: {
    label: "Draft",
    className: "bg-surface-muted text-ink-secondary border-border-strong",
    icon: FileEdit,
  },
};

export function StatusBadge({ status }: { status: ListingStatus }) {
  const cfg = statusConfig[status];
  const Icon = cfg.icon;
  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-xs font-semibold ${cfg.className}`}
    >
      <Icon className="h-3.5 w-3.5" />
      {cfg.label}
    </span>
  );
}
