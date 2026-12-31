import { useEffect, useRef, useState } from "react";
import {
  Check,
  LogOut,
  PanelLeft,
  PanelTop,
  UserRound,
} from "lucide-react";
import type { AdminLayout } from "../../utils/adminLayout";

export function ProfileMenu({
  isLive,
  onSignOut,
  showName = true,
  direction = "up",
  align = "left",
  layout,
  onLayoutChange,
  showLayoutOption = true,
}: {
  isLive: boolean;
  onSignOut?: () => void;
  showName?: boolean;
  direction?: "up" | "down";
  align?: "left" | "right";
  layout?: AdminLayout;
  onLayoutChange?: (layout: AdminLayout) => void;
  showLayoutOption?: boolean;
}) {
  const [open, setOpen] = useState(false);
  const ref = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;
    function onPointerDown(e: MouseEvent) {
      if (ref.current && !ref.current.contains(e.target as Node)) {
        setOpen(false);
      }
    }
    function onKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") setOpen(false);
    }
    document.addEventListener("mousedown", onPointerDown);
    window.addEventListener("keydown", onKeyDown);
    return () => {
      document.removeEventListener("mousedown", onPointerDown);
      window.removeEventListener("keydown", onKeyDown);
    };
  }, [open]);

  const posClass = `${direction === "up" ? "bottom-full mb-2" : "top-full mt-2"} ${
    align === "right" ? "right-0" : "left-0"
  }`;

  return (
    <div ref={ref} className={`relative ${showName ? "min-w-0 flex-1" : ""}`}>
      <button
        type="button"
        aria-label="Operator profile menu"
        title="Operator"
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className={`flex items-center rounded-[8px] text-left transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground ${
          showName
            ? "h-10 w-full gap-2.5 px-1.5"
            : "h-9 w-9 justify-center"
        }`}
      >
        <span className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-full border border-sidebar-border bg-sidebar-accent text-sidebar-accent-foreground">
          <UserRound className="h-[16px] w-[16px]" strokeWidth={1.75} />
        </span>
        {showName && (
          <span className="min-w-0 flex-1">
            <span className="block truncate text-[13px] font-semibold leading-4 text-sidebar-foreground">
              Operator
            </span>
            <span className="block truncate text-[12px] leading-4 text-sidebar-muted">
              {isLive ? "Live" : "Demo"}
            </span>
          </span>
        )}
      </button>

      {open && (
        <div
          className={`shadow-float absolute z-50 w-52 rounded-[12px] border border-border bg-popover p-1.5 text-popover-foreground ${posClass}`}
        >
          <div className="px-2.5 py-2">
            <p className="text-[13px] font-semibold text-foreground">
              Operator
            </p>
            <p className="text-[12px] text-muted-foreground">
              {isLive ? "Live workspace" : "Demo workspace"}
            </p>
          </div>
          {showLayoutOption && layout && onLayoutChange && (
            <>
              <div className="my-1 border-t border-border" />
              <div className="hidden min-[900px]:block">
                <p className="px-2.5 pt-1.5 pb-1 text-[12px] font-medium text-muted-foreground">
                  Layout
                </p>
                <div role="radiogroup" aria-label="Workspace layout" className="space-y-0.5">
                  {(
                    [
                      { id: "sidebar", label: "Sidebar", icon: PanelLeft },
                      { id: "topbar", label: "Top bar", icon: PanelTop },
                    ] as const
                  ).map((opt) => {
                    const Icon = opt.icon;
                    const checked = layout === opt.id;
                    return (
                      <button
                        key={opt.id}
                        type="button"
                        role="radio"
                        aria-checked={checked}
                        onClick={() => onLayoutChange(opt.id)}
                        className={`flex h-9 w-full items-center justify-between gap-2 rounded-[8px] px-2.5 text-left text-[13px] font-medium transition-colors ${
                          checked
                            ? "bg-primary-soft text-primary"
                            : "text-foreground hover:bg-accent"
                        }`}
                      >
                        <span className="flex items-center gap-2">
                          <Icon className="h-[16px] w-[16px]" strokeWidth={1.75} />
                          {opt.label}
                        </span>
                        {checked && (
                          <Check className="h-3.5 w-3.5 shrink-0" strokeWidth={2.2} />
                        )}
                      </button>
                    );
                  })}
                </div>
              </div>
            </>
          )}
          {onSignOut && (
            <>
              <div className="my-1 border-t border-border" />
              <button
                type="button"
                onClick={() => {
                  setOpen(false);
                  onSignOut();
                }}
                className="flex h-9 w-full items-center gap-2 rounded-[8px] px-2.5 text-left text-[13px] font-medium text-destructive hover:bg-danger-bg"
              >
                <LogOut className="h-[16px] w-[16px]" strokeWidth={1.75} />
                Sign out
              </button>
            </>
          )}
        </div>
      )}
    </div>
  );
}
