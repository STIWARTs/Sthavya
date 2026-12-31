import { Component, lazy, Suspense, useState, type ReactNode } from "react";
import { AlertTriangle, Car, Check, CircleX, Ruler } from "lucide-react";
import {
  evaluateVehicleFit,
  VEHICLE_DIMENSIONS,
  type BayFitVerdict,
} from "../utils/bayFit";
import { formatSize, formatVehicleType } from "../utils/format";

export { evaluateVehicleFit, VEHICLE_DIMENSIONS };

const BayFit3D = lazy(() => import("./BayFit3D"));

const UNITS_PER_METRE = 80;

class WebGLErrorBoundary extends Component<
  { fallback: ReactNode; onError: () => void; children: ReactNode },
  { hasError: boolean }
> {
  state = { hasError: false };

  static getDerivedStateFromError() {
    return { hasError: true };
  }

  componentDidCatch() {
    this.props.onError();
  }

  render() {
    if (this.state.hasError) return this.props.fallback;
    return this.props.children;
  }
}

function pickRepresentativeVehicle(vehicleTypes: string[]): {
  key: string;
  lengthM: number;
  widthM: number;
} {
  const priority = ["SUV", "SEDAN", "HATCHBACK", "TWO_WHEELER"];
  for (const key of priority) {
    if (vehicleTypes.includes(key)) {
      const spec = VEHICLE_DIMENSIONS[key];
      return { key, lengthM: spec.lengthM, widthM: spec.widthM };
    }
  }
  const fallback = VEHICLE_DIMENSIONS.SEDAN;
  return { key: "SEDAN", lengthM: fallback.lengthM, widthM: fallback.widthM };
}

function verdictStyle(verdict: BayFitVerdict): string {
  if (verdict === "Fits") return "text-success";
  if (verdict === "Does not fit") return "text-danger";
  if (verdict === "Tight") return "text-warning";
  return "text-muted-foreground";
}

export function BayPlan({
  lengthM,
  widthM,
  vehicleTypes,
}: {
  lengthM: number | null;
  widthM: number | null;
  vehicleTypes: string[];
}) {
  const [view, setView] = useState<"2D" | "3D">("2D");
  const [webglUnavailable, setWebglUnavailable] = useState(false);

  if (lengthM == null || widthM == null || lengthM <= 0 || widthM <= 0) {
    return (
      <div className="flex flex-col justify-between rounded-[12px] border border-border bg-card p-4">
        <div className="flex items-center gap-1.5 text-[13px] font-semibold text-foreground">
          <Ruler className="h-4 w-4 text-muted-foreground" strokeWidth={1.75} />
          Bay fit
        </div>
        <div className="my-6 text-center text-sm text-muted-foreground">
          Not enough data — dimensions not provided.
        </div>
      </div>
    );
  }

  const bayW = Math.round(lengthM * UNITS_PER_METRE);
  const bayH = Math.round(widthM * UNITS_PER_METRE);
  const padLeft = 30;
  const padTop = 20;
  const padRight = 30;
  const padBottom = 40;
  const viewW = padLeft + bayW + padRight;
  const viewH = padTop + bayH + padBottom;

  const vehicle = pickRepresentativeVehicle(vehicleTypes);
  const repVerdict = evaluateVehicleFit(vehicle.key, lengthM, widthM);
  const carW = Math.round(vehicle.lengthM * UNITS_PER_METRE);
  const carH = Math.round(vehicle.widthM * UNITS_PER_METRE);
  const carX = padLeft + Math.round((bayW - carW) / 2);
  const carY = padTop + Math.round((bayH - carH) / 2);
  const isTwoWheeler = vehicle.key === "TWO_WHEELER";

  const plan2D = (
    <div className="w-full overflow-hidden rounded-[8px] border border-border bg-card p-2">
      <svg
        xmlns="http://www.w3.org/2000/svg"
        viewBox={`0 0 ${viewW} ${viewH}`}
        role="img"
        aria-label={`${lengthM.toFixed(1)} by ${widthM.toFixed(1)} metre bay with a ${formatVehicleType(vehicle.key).toLowerCase()}, to scale`}
        className="h-auto max-h-[220px] w-full"
      >
        <rect
          x={padLeft}
          y={padTop}
          width={bayW}
          height={bayH}
          fill="var(--muted)"
        />
        <path
          d={`M${padLeft + bayW} ${padTop}H${padLeft}V${padTop + bayH}H${padLeft + bayW}`}
          fill="none"
          stroke="var(--signal)"
          strokeWidth="5"
        />
        <path
          d={`M${padLeft + bayW} ${padTop}V${padTop + bayH}`}
          stroke="var(--input)"
          strokeWidth="2"
          strokeDasharray="6 6"
        />

        {isTwoWheeler ? (
          <g transform={`translate(${carX} ${carY})`}>
            <rect
              width={carW}
              height={carH}
              rx={Math.round(carH * 0.45)}
              fill="var(--primary-soft)"
              stroke="var(--primary)"
              strokeWidth="2.5"
            />
            <rect
              x={Math.round(carW * 0.28)}
              y={Math.round(carH * 0.2)}
              width={Math.round(carW * 0.36)}
              height={Math.round(carH * 0.6)}
              rx="6"
              fill="var(--primary)"
              opacity="0.85"
            />
          </g>
        ) : (
          <g transform={`translate(${carX} ${carY})`}>
            <g fill="var(--foreground)">
              <rect
                x={Math.round(carW * 0.147)}
                y={-5}
                width={Math.round(carW * 0.158)}
                height={12}
                rx="4"
              />
              <rect
                x={Math.round(carW * 0.147)}
                y={carH - 7}
                width={Math.round(carW * 0.158)}
                height={12}
                rx="4"
              />
              <rect
                x={Math.round(carW * 0.723)}
                y={-5}
                width={Math.round(carW * 0.158)}
                height={12}
                rx="4"
              />
              <rect
                x={Math.round(carW * 0.723)}
                y={carH - 7}
                width={Math.round(carW * 0.158)}
                height={12}
                rx="4"
              />
            </g>
            <rect
              width={carW}
              height={carH}
              rx={Math.round(carH * 0.3)}
              fill="var(--primary-soft)"
              stroke="var(--primary)"
              strokeWidth="3"
            />
            <path
              d={`M${Math.round(carW * 0.283)} ${Math.round(carH * 0.153)}Q${Math.round(carW * 0.245)} ${Math.round(carH * 0.5)} ${Math.round(carW * 0.283)} ${Math.round(carH * 0.847)}L${Math.round(carW * 0.375)} ${Math.round(carH * 0.764)}V${Math.round(carH * 0.236)}Z`}
              fill="var(--primary)"
              opacity=".85"
            />
            <rect
              x={Math.round(carW * 0.397)}
              y={Math.round(carH * 0.18)}
              width={Math.round(carW * 0.288)}
              height={Math.round(carH * 0.639)}
              rx="12"
              fill="none"
              stroke="var(--primary)"
              strokeWidth="2.5"
            />
            <path
              d={`M${Math.round(carW * 0.712)} ${Math.round(carH * 0.236)}L${Math.round(carW * 0.783)} ${Math.round(carH * 0.18)}Q${Math.round(carW * 0.81)} ${Math.round(carH * 0.5)} ${Math.round(carW * 0.783)} ${Math.round(carH * 0.819)}L${Math.round(carW * 0.712)} ${Math.round(carH * 0.764)}Z`}
              fill="var(--primary)"
              opacity=".85"
            />
          </g>
        )}

        <g stroke="var(--muted-foreground)" strokeWidth="1.5" fill="none">
          <path
            d={`M${padLeft} ${padTop + bayH + 20}H${padLeft + bayW}M${padLeft} ${padTop + bayH + 14}V${padTop + bayH + 26}M${padLeft + bayW} ${padTop + bayH + 14}V${padTop + bayH + 26}M14 ${padTop}V${padTop + bayH}M8 ${padTop}H20M8 ${padTop + bayH}H20`}
          />
        </g>
        <g
          fontFamily="Figtree Variable, system-ui, sans-serif"
          fontSize="13"
          fill="var(--foreground)"
          textAnchor="middle"
        >
          <rect
            x={padLeft + bayW / 2 - 28}
            y={padTop + bayH + 12}
            width="56"
            height="16"
            fill="var(--card)"
          />
          <text x={padLeft + bayW / 2} y={padTop + bayH + 25}>
            {lengthM.toFixed(1)} m
          </text>
          <rect
            x="0"
            y={padTop + bayH / 2 - 28}
            width="28"
            height="56"
            fill="var(--card)"
          />
          <text transform={`translate(18 ${padTop + bayH / 2}) rotate(-90)`}>
            {widthM.toFixed(1)} m
          </text>
        </g>
      </svg>
    </div>
  );

  return (
    <div className="bay-brackets flex flex-col gap-3 rounded-[12px] border border-border bg-card p-4">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center gap-1.5 text-[13px] font-semibold text-foreground">
          <Ruler className="h-4 w-4 text-muted-foreground" strokeWidth={1.75} />
          Bay fit
        </div>
        <div className="flex items-center gap-2">
          <span className="text-[12px] text-muted-foreground tabular-nums">
            {formatSize(lengthM, widthM)}
          </span>
          {!webglUnavailable && (
            <div
              role="group"
              aria-label="Bay view mode"
              className="inline-flex rounded-[8px] border border-border bg-muted p-0.5 text-[12px]"
            >
              <button
                type="button"
                aria-pressed={view === "2D"}
                onClick={() => setView("2D")}
                className={`h-7 rounded-[6px] px-2 font-medium transition-colors ${
                  view === "2D"
                    ? "bg-card text-foreground"
                    : "text-muted-foreground hover:text-foreground"
                }`}
              >
                2D
              </button>
              <button
                type="button"
                aria-pressed={view === "3D"}
                onClick={() => setView("3D")}
                className={`h-7 rounded-[6px] px-2 font-medium transition-colors ${
                  view === "3D"
                    ? "bg-card text-foreground"
                    : "text-muted-foreground hover:text-foreground"
                }`}
              >
                3D
              </button>
            </div>
          )}
        </div>
      </div>

      {view === "3D" && !webglUnavailable ? (
        <WebGLErrorBoundary
          fallback={plan2D}
          onError={() => {
            setWebglUnavailable(true);
            setView("2D");
          }}
        >
          <Suspense
            fallback={
              <div className="flex h-[220px] items-center justify-center rounded-[8px] border border-border bg-muted text-[13px] text-muted-foreground">
                Loading 3D view...
              </div>
            }
          >
            <BayFit3D
              lengthM={lengthM}
              widthM={widthM}
              vehicleKey={vehicle.key}
              verdict={repVerdict}
              onFallback={() => {
                setWebglUnavailable(true);
                setView("2D");
              }}
            />
          </Suspense>
        </WebGLErrorBoundary>
      ) : (
        plan2D
      )}

      <ul className="space-y-1.5 text-[12px]">
        {vehicleTypes.length === 0 ? (
          <li className="text-muted-foreground">Not enough data — no vehicle types listed.</li>
        ) : (
          vehicleTypes.map((vt) => {
            const fit = evaluateVehicleFit(vt, lengthM, widthM);
            return (
              <li
                key={vt}
                className="flex items-center justify-between gap-2 rounded-[8px] bg-muted/60 px-2.5 py-1.5"
              >
                <span className="inline-flex items-center gap-1.5 font-medium text-foreground">
                  <Car className="h-3.5 w-3.5 text-muted-foreground" strokeWidth={1.75} />
                  {formatVehicleType(vt)}
                </span>
                <span
                  className={`inline-flex items-center gap-1 font-semibold ${verdictStyle(fit)}`}
                >
                  {fit === "Fits" ? (
                    <Check className="h-3.5 w-3.5" strokeWidth={1.75} />
                  ) : fit === "Does not fit" ? (
                    <CircleX className="h-3.5 w-3.5" strokeWidth={1.75} />
                  ) : (
                    <AlertTriangle className="h-3.5 w-3.5" strokeWidth={1.75} />
                  )}
                  {fit}
                </span>
              </li>
            );
          })
        )}
      </ul>
    </div>
  );
}
