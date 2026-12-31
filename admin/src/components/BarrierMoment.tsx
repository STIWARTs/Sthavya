import { useRef } from "react";
import gsap from "gsap";
import { useGSAP } from "@gsap/react";

gsap.registerPlugin(useGSAP);

export type BarrierMode = "approve" | "reject" | "cleared";

export function BarrierMoment({ mode }: { mode: BarrierMode }) {
  const containerRef = useRef<HTMLDivElement>(null);

  useGSAP(
    () => {
      const reduced =
        typeof window !== "undefined" &&
        typeof window.matchMedia === "function" &&
        window.matchMedia("(prefers-reduced-motion: reduce)").matches;

      if (mode === "approve") {
        if (reduced) {
          gsap.set(".bm-arm", { rotation: -75, transformOrigin: "left center" });
          gsap.set(".bm-car", { x: 88, opacity: 1 });
          return;
        }
        const tl = gsap.timeline();
        tl.to(".bm-arm", {
          rotation: -75,
          transformOrigin: "left center",
          duration: 0.3,
          ease: "power2.out",
        }).to(
          ".bm-car",
          {
            x: 88,
            duration: 0.6,
            ease: "power2.inOut",
          },
          "-=0.05",
        );
      } else if (mode === "reject") {
        if (reduced) return;
        gsap.fromTo(
          ".bm-arm",
          { x: -4 },
          {
            x: 0,
            duration: 0.3,
            ease: "elastic.out(1.4, 0.35)",
          },
        );
      } else if (mode === "cleared") {
        if (reduced) {
          gsap.set(".bm-car", { x: 46 });
          return;
        }
        gsap.fromTo(
          ".bm-car",
          { x: 0 },
          {
            x: 46,
            duration: 1.2,
            ease: "power2.out",
          },
        );
      }
    },
    { scope: containerRef, dependencies: [mode] },
  );

  return (
    <div
      ref={containerRef}
      aria-hidden="true"
      className="flex h-10 w-full max-w-[140px] items-center overflow-hidden rounded-[8px] border border-border bg-muted/50 px-2"
    >
      <svg viewBox="0 0 132 32" className="h-8 w-full">
        {/* Road baseline */}
        <line
          x1="4"
          y1="27"
          x2="128"
          y2="27"
          stroke="var(--border)"
          strokeWidth="2"
        />

        {/* Barrier post & pivoting arm */}
        <rect x="64" y="13" width="6" height="14" rx="1.5" fill="var(--foreground)" />
        <g className="bm-arm">
          <rect
            x="67"
            y="14"
            width="30"
            height="4"
            rx="2"
            fill={mode === "reject" ? "var(--danger)" : "var(--signal)"}
          />
        </g>

        {/* Simple geometric car */}
        <g className="bm-car">
          <rect
            x="6"
            y="16"
            width="28"
            height="9"
            rx="3"
            fill="var(--primary)"
          />
          <rect
            x="11"
            y="11"
            width="16"
            height="6"
            rx="2"
            fill="var(--primary-hover)"
          />
          <circle cx="13" cy="26" r="2.6" fill="var(--foreground)" />
          <circle cx="27" cy="26" r="2.6" fill="var(--foreground)" />
        </g>
      </svg>
    </div>
  );
}
