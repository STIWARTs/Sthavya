import { useEffect, useRef, useState } from "react";
import { Check, Palette } from "lucide-react";
import {
  ADMIN_THEMES,
  getThemeOption,
  runThemeCircleTransition,
  type AdminThemeChoice,
} from "../utils/adminTheme";

export function ThemePicker({
  value,
  onChange,
  compact = false,
  placement = "right",
}: {
  value: AdminThemeChoice;
  onChange: (choice: AdminThemeChoice) => void;
  compact?: boolean;
  placement?: "right" | "bottom-end";
}) {
  const [open, setOpen] = useState(false);
  const [focusedIndex, setFocusedIndex] = useState(() =>
    Math.max(
      0,
      ADMIN_THEMES.findIndex((t) => t.id === value),
    ),
  );
  const containerRef = useRef<HTMLDivElement>(null);
  const optionRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const current = getThemeOption(value);

  useEffect(() => {
    if (!open) return;
    const idx = Math.max(
      0,
      ADMIN_THEMES.findIndex((t) => t.id === value),
    );
    setFocusedIndex(idx);
    window.setTimeout(() => optionRefs.current[idx]?.focus(), 0);
  }, [open, value]);

  useEffect(() => {
    if (!open) return;
    function onPointerDown(e: MouseEvent) {
      if (
        containerRef.current &&
        !containerRef.current.contains(e.target as Node)
      ) {
        setOpen(false);
      }
    }
    function onKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") {
        e.preventDefault();
        setOpen(false);
      }
    }
    document.addEventListener("mousedown", onPointerDown);
    window.addEventListener("keydown", onKeyDown);
    return () => {
      document.removeEventListener("mousedown", onPointerDown);
      window.removeEventListener("keydown", onKeyDown);
    };
  }, [open]);

  function selectTheme(id: AdminThemeChoice, originEl: HTMLElement | null) {
    runThemeCircleTransition(originEl, () => {
      onChange(id);
    });
  }

  function handleRadioKeyDown(e: React.KeyboardEvent, idx: number) {
    let nextIdx = idx;
    if (e.key === "ArrowRight" || e.key === "ArrowDown") {
      e.preventDefault();
      nextIdx = (idx + 1) % ADMIN_THEMES.length;
    } else if (e.key === "ArrowLeft" || e.key === "ArrowUp") {
      e.preventDefault();
      nextIdx = (idx - 1 + ADMIN_THEMES.length) % ADMIN_THEMES.length;
    } else if (e.key === "Enter" || e.key === " ") {
      e.preventDefault();
      selectTheme(ADMIN_THEMES[idx].id, optionRefs.current[idx]);
      return;
    } else {
      return;
    }
    setFocusedIndex(nextIdx);
    optionRefs.current[nextIdx]?.focus();
  }

  return (
    <div ref={containerRef} className="relative w-full">
      {compact ? (
        <div className="flex justify-center">
          <button
            type="button"
            aria-label={`Theme: ${current.label}`}
            aria-haspopup="dialog"
            aria-expanded={open}
            title={`Theme: ${current.label}`}
            onClick={() => setOpen((o) => !o)}
            className="inline-flex h-9 w-9 items-center justify-center rounded-[8px] border border-sidebar-border bg-sidebar text-sidebar-foreground transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
          >
            <Palette className="h-[18px] w-[18px]" strokeWidth={1.75} />
          </button>
        </div>
      ) : (
        <button
          type="button"
          aria-label={`Theme: ${current.label}`}
          aria-haspopup="dialog"
          aria-expanded={open}
          onClick={() => setOpen((o) => !o)}
          className="flex h-9 w-full items-center justify-between gap-2 rounded-[8px] border border-sidebar-border bg-sidebar px-2.5 text-[13px] font-medium text-sidebar-foreground transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
        >
          <span className="flex min-w-0 items-center gap-2">
            <span className="flex shrink-0 items-center -space-x-1" aria-hidden="true">
              <span
                className="h-3 w-3 rounded-full border border-sidebar"
                style={{ backgroundColor: current.dotA }}
              />
              <span
                className="h-3 w-3 rounded-full border border-sidebar"
                style={{ backgroundColor: current.dotB }}
              />
            </span>
            <span className="truncate">Theme</span>
          </span>
          <span className="truncate text-[12px] opacity-80">
            {current.label}
          </span>
        </button>
      )}

      {open && (
        <div
          role="dialog"
          aria-label="Choose theme"
          className={`shadow-float absolute z-50 w-[312px] rounded-[12px] border border-border bg-popover p-3 text-popover-foreground ${
            placement === "bottom-end"
              ? "top-full right-0 mt-2"
              : "bottom-0 left-full ml-2"
          }`}
        >
          <p className="mb-2.5 text-[13px] font-semibold text-foreground">
            Theme
          </p>
          <div
            role="radiogroup"
            aria-label="Admin colour theme"
            className="grid grid-cols-2 gap-2"
          >
            {ADMIN_THEMES.map((theme, idx) => {
              const isSelected = theme.id === value;
              return (
                <button
                  key={theme.id}
                  ref={(el) => {
                    optionRefs.current[idx] = el;
                  }}
                  type="button"
                  role="radio"
                  aria-checked={isSelected}
                  tabIndex={focusedIndex === idx ? 0 : -1}
                  onKeyDown={(e) => handleRadioKeyDown(e, idx)}
                  onClick={(e) => selectTheme(theme.id, e.currentTarget)}
                  className={`flex flex-col gap-1.5 rounded-[10px] border p-2 text-left transition-colors ${
                    isSelected
                      ? "border-primary bg-primary-soft/50"
                      : "border-border bg-card hover:bg-accent"
                  }`}
                >
                  {/* Tiny CSS drawing of sidebar, card, and button */}
                  <div
                    aria-hidden="true"
                    className="flex h-11 w-full overflow-hidden rounded-[6px] border"
                    style={{
                      backgroundColor: theme.preview.bg,
                      borderColor: theme.preview.border,
                    }}
                  >
                    <div
                      className="h-full w-4 shrink-0"
                      style={{ backgroundColor: theme.preview.sidebar }}
                    />
                    <div className="flex flex-1 flex-col justify-between p-1.5">
                      <div
                        className="h-3.5 w-full rounded-[3px] border"
                        style={{
                          backgroundColor: theme.preview.card,
                          borderColor: theme.preview.border,
                        }}
                      />
                      <div
                        className="h-2.5 w-8 rounded-[3px]"
                        style={{ backgroundColor: theme.preview.primary }}
                      />
                    </div>
                  </div>

                  <div className="flex w-full items-center justify-between gap-1">
                    <span className="truncate text-[12px] font-semibold text-foreground">
                      {theme.label}
                    </span>
                    {isSelected && (
                      <Check
                        className="h-3.5 w-3.5 shrink-0 text-primary"
                        strokeWidth={2.2}
                      />
                    )}
                  </div>
                </button>
              );
            })}
          </div>
        </div>
      )}
    </div>
  );
}
