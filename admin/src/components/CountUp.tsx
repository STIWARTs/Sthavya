import { useEffect, useState } from "react";

const seenKeys = new Set<string>();

export function CountUp({
  value,
  sessionKey,
  durationMs = 600,
}: {
  value: number;
  sessionKey: string;
  durationMs?: number;
}) {
  const shouldAnimate =
    typeof window !== "undefined" &&
    !seenKeys.has(sessionKey) &&
    !(
      typeof window.matchMedia === "function" &&
      window.matchMedia("(prefers-reduced-motion: reduce)").matches
    ) &&
    value > 0;

  const [display, setDisplay] = useState<number>(shouldAnimate ? 0 : value);

  useEffect(() => {
    if (!shouldAnimate) {
      seenKeys.add(sessionKey);
      setDisplay(value);
      return;
    }

    seenKeys.add(sessionKey);
    const start = performance.now();
    let frameId = 0;

    function tick(now: number) {
      const elapsed = now - start;
      const t = Math.min(1, elapsed / durationMs);
      // cubic-bezier(0.2, 0, 0, 1) ease-out approximation
      const eased = 1 - (1 - t) ** 3;
      setDisplay(Math.round(eased * value));
      if (t < 1) {
        frameId = window.requestAnimationFrame(tick);
      }
    }

    frameId = window.requestAnimationFrame(tick);
    return () => window.cancelAnimationFrame(frameId);
  }, [value, sessionKey, durationMs, shouldAnimate]);

  return <>{display}</>;
}
