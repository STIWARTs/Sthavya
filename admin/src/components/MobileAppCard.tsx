import { Download } from "lucide-react";

export const LATEST_RELEASE_URL =
  "https://github.com/STIWARTs/Sthavya/releases/latest";

export function MobileAppCard({ compact = false }: { compact?: boolean }) {
  if (compact) {
    return (
      <a
        href={LATEST_RELEASE_URL}
        target="_blank"
        rel="noopener noreferrer"
        title="Get the Android app"
        aria-label="Get the Android app"
        className="inline-flex h-9 w-9 items-center justify-center rounded-[8px] border border-border bg-card text-foreground transition-colors hover:bg-accent"
      >
        <Download className="h-[18px] w-[18px]" strokeWidth={1.75} />
      </a>
    );
  }

  return (
    <a
      href={LATEST_RELEASE_URL}
      target="_blank"
      rel="noopener noreferrer"
      aria-label="Get the Android app"
      className="flex h-9 w-full items-center gap-2.5 rounded-[8px] border border-border bg-card px-3 text-[13px] font-medium text-foreground transition-colors hover:bg-accent"
    >
      <Download
        className="h-[16px] w-[16px] shrink-0 text-primary"
        strokeWidth={1.75}
        aria-hidden="true"
      />
      <span className="truncate">Get the Android app</span>
    </a>
  );
}
