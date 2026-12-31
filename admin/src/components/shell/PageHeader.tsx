import type { ReactNode } from "react";

export function PageHeader({
  title,
  toolbar,
  className = "",
}: {
  title: string;
  toolbar?: ReactNode;
  className?: string;
}) {
  return (
    <div
      className={`flex flex-wrap items-center justify-between gap-3 ${className}`}
    >
      <h1 className="truncate font-heading text-[24px] font-bold leading-8 tracking-tight text-foreground">
        {title}
      </h1>
      {toolbar && (
        <div className="flex flex-wrap items-center gap-2">{toolbar}</div>
      )}
    </div>
  );
}
