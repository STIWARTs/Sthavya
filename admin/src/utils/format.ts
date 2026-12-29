const inrFormatter = new Intl.NumberFormat("en-IN", {
  style: "currency",
  currency: "INR",
  minimumFractionDigits: 0,
  maximumFractionDigits: 2,
});

export function formatMoney(paise: number | null | undefined): string {
  if (paise == null || Number.isNaN(paise)) return "—";
  return inrFormatter.format(paise / 100);
}

export function formatDateTime(iso: string | null | undefined): string {
  if (!iso) return "—";
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return "—";

  const datePart = new Intl.DateTimeFormat("en-GB", {
    day: "numeric",
    month: "short",
    year: "numeric",
    timeZone: "Asia/Kolkata",
  }).format(date);

  const timePart = new Intl.DateTimeFormat("en-GB", {
    hour: "numeric",
    minute: "2-digit",
    hour12: true,
    timeZone: "Asia/Kolkata",
  })
    .format(date)
    .toLowerCase();

  return `${datePart}, ${timePart}`;
}

export function formatWaitDuration(iso: string | null | undefined): string {
  if (!iso) return "—";
  const created = new Date(iso).getTime();
  if (Number.isNaN(created)) return "—";
  const diffMs = Math.max(0, Date.now() - created);
  const mins = Math.floor(diffMs / 60000);
  if (mins < 60) return `${Math.max(1, mins)}m`;
  const hours = Math.floor(mins / 60);
  if (hours < 24) return `${hours}h`;
  const days = Math.floor(hours / 24);
  const remHours = hours % 24;
  return remHours > 0 ? `${days}d ${remHours}h` : `${days}d`;
}

export function formatShortRef(uuid: string): string {
  return `BK-${uuid.slice(0, 8).toUpperCase()}`;
}

export function formatSize(
  lengthM: number | null | undefined,
  widthM: number | null | undefined,
): string {
  if (lengthM == null || widthM == null) return "—";
  return `${lengthM.toFixed(1)} m × ${widthM.toFixed(1)} m`;
}

export function maskPhone(phone: string | null | undefined): string {
  if (!phone) return "—";
  const digits = phone.replace(/\D/g, "");
  if (digits.length < 5) return phone;
  const lastThree = digits.slice(-3);
  const firstTwo = digits.slice(-10, -8) || digits.slice(0, 2);
  return `+91 ${firstTwo}••• ••${lastThree}`;
}

const vehicleLabels: Record<string, string> = {
  TWO_WHEELER: "Two-wheeler",
  HATCHBACK: "Hatchback",
  SEDAN: "Sedan",
  SUV: "SUV",
};

export function formatVehicleType(raw: string): string {
  return vehicleLabels[raw] ?? raw;
}

const parkingTypeLabels: Record<string, string> = {
  COVERED: "Covered",
  OPEN: "Open",
};

export function formatParkingType(raw: string | null | undefined): string {
  if (!raw) return "Unspecified";
  return parkingTypeLabels[raw] ?? raw;
}

const documentTypeLabels: Record<string, string> = {
  AUTHORITY: "Authority document",
  OWNERSHIP: "Ownership document",
  OTHER: "Supporting document",
};

export function formatDocumentType(raw: string): string {
  return documentTypeLabels[raw] ?? raw;
}

const docReviewLabels: Record<string, string> = {
  PENDING: "Pending",
  ACCEPTED: "Accepted",
  REJECTED: "Rejected",
};

export function formatDocReviewStatus(raw: string): string {
  return docReviewLabels[raw] ?? raw;
}
