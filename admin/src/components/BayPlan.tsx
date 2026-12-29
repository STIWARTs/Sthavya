import { Car, Check, AlertTriangle, Ruler } from "lucide-react";
import { formatSize, formatVehicleType } from "../utils/format";

const UNITS_PER_METRE = 80;

export const VEHICLE_DIMENSIONS: Record<
  string,
  { lengthM: number; widthM: number; clearLengthM: number; clearWidthM: number }
> = {
  TWO_WHEELER: { lengthM: 2.0, widthM: 0.8, clearLengthM: 0.2, clearWidthM: 0.2 },
  HATCHBACK: { lengthM: 3.9, widthM: 1.75, clearLengthM: 0.4, clearWidthM: 0.6 },
  SEDAN: { lengthM: 4.6, widthM: 1.8, clearLengthM: 0.4, clearWidthM: 0.6 },
  SUV: { lengthM: 4.8, widthM: 1.9, clearLengthM: 0.4, clearWidthM: 0.6 },
};

export function evaluateVehicleFit(
  vehicleType: string,
  bayLengthM: number | null,
  bayWidthM: number | null,
): "Fits" | "Tight or too big" | "Unknown" {
  if (bayLengthM == null || bayWidthM == null) return "Unknown";
  const spec = VEHICLE_DIMENSIONS[vehicleType];
  if (!spec) return "Unknown";
  const fits =
    bayLengthM >= spec.lengthM + spec.clearLengthM - 1e-6 &&
    bayWidthM >= spec.widthM + spec.clearWidthM - 1e-6;
  return fits ? "Fits" : "Tight or too big";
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

export function BayPlan({
  lengthM,
  widthM,
  vehicleTypes,
}: {
  lengthM: number | null;
  widthM: number | null;
  vehicleTypes: string[];
}) {
  if (lengthM == null || widthM == null || lengthM <= 0 || widthM <= 0) {
    return (
      <div className="flex flex-col justify-between rounded-xl border border-line bg-surface p-4">
        <div className="flex items-center gap-1.5 text-[13px] font-medium text-ink-700">
          <Ruler className="h-4 w-4 text-ink-500" strokeWidth={1.75} />
          Bay plan
        </div>
        <div className="my-6 text-center text-sm text-ink-500">
          Dimensions not provided.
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
  const carW = Math.round(vehicle.lengthM * UNITS_PER_METRE);
  const carH = Math.round(vehicle.widthM * UNITS_PER_METRE);
  const carX = padLeft + Math.round((bayW - carW) / 2);
  const carY = padTop + Math.round((bayH - carH) / 2);

  const isTwoWheeler = vehicle.key === "TWO_WHEELER";

  return (
    <div className="flex flex-col gap-3 rounded-xl border border-line bg-surface p-4">
      <div className="flex items-center justify-between gap-2">
        <div className="flex items-center gap-1.5 text-[13px] font-medium text-ink-700">
          <Ruler className="h-4 w-4 text-ink-500" strokeWidth={1.75} />
          Bay plan
        </div>
        <span className="text-xs text-ink-500 tabular-nums">
          {formatSize(lengthM, widthM)}
        </span>
      </div>

      <div className="w-full overflow-hidden rounded-lg border border-line bg-surface p-2">
        <svg
          xmlns="http://www.w3.org/2000/svg"
          viewBox={`0 0 ${viewW} ${viewH}`}
          role="img"
          aria-label={`${lengthM.toFixed(1)} by ${widthM.toFixed(1)} metre bay with a ${formatVehicleType(vehicle.key).toLowerCase()}, to scale`}
          className="h-auto w-full max-h-[220px]"
        >
          <rect
            x={padLeft}
            y={padTop}
            width={bayW}
            height={bayH}
            fill="var(--ground)"
          />
          {/* Three solid yellow bay lines */}
          <path
            d={`M${padLeft + bayW} ${padTop}H${padLeft}V${padTop + bayH}H${padLeft + bayW}`}
            fill="none"
            stroke="var(--marking)"
            strokeWidth="5"
          />
          {/* Dashed entry side */}
          <path
            d={`M${padLeft + bayW} ${padTop}V${padTop + bayH}`}
            stroke="var(--control-border)"
            strokeWidth="2"
            strokeDasharray="6 6"
          />

          {/* Scaled vehicle centered inside bay */}
          {isTwoWheeler ? (
            <g transform={`translate(${carX} ${carY})`}>
              <rect
                width={carW}
                height={carH}
                rx={Math.round(carH * 0.45)}
                fill="var(--blue-50)"
                stroke="var(--blue-600)"
                strokeWidth="2.5"
              />
              <rect
                x={Math.round(carW * 0.28)}
                y={Math.round(carH * 0.2)}
                width={Math.round(carW * 0.36)}
                height={Math.round(carH * 0.6)}
                rx="6"
                fill="var(--blue-600)"
                opacity="0.85"
              />
            </g>
          ) : (
            <g transform={`translate(${carX} ${carY})`}>
              <g fill="var(--ink-900)">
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
                fill="var(--blue-50)"
                stroke="var(--blue-600)"
                strokeWidth="3"
              />
              <path
                d={`M${Math.round(carW * 0.283)} ${Math.round(carH * 0.153)}Q${Math.round(carW * 0.245)} ${Math.round(carH * 0.5)} ${Math.round(carW * 0.283)} ${Math.round(carH * 0.847)}L${Math.round(carW * 0.375)} ${Math.round(carH * 0.764)}V${Math.round(carH * 0.236)}Z`}
                fill="var(--blue-600)"
                opacity=".85"
              />
              <rect
                x={Math.round(carW * 0.397)}
                y={Math.round(carH * 0.18)}
                width={Math.round(carW * 0.288)}
                height={Math.round(carH * 0.639)}
                rx="12"
                fill="none"
                stroke="var(--blue-600)"
                strokeWidth="2.5"
              />
              <path
                d={`M${Math.round(carW * 0.712)} ${Math.round(carH * 0.236)}L${Math.round(carW * 0.783)} ${Math.round(carH * 0.18)}Q${Math.round(carW * 0.81)} ${Math.round(carH * 0.5)} ${Math.round(carW * 0.783)} ${Math.round(carH * 0.819)}L${Math.round(carW * 0.712)} ${Math.round(carH * 0.764)}Z`}
                fill="var(--blue-600)"
                opacity=".85"
              />
            </g>
          )}

          {/* Dimension lines outside */}
          <g stroke="var(--ink-500)" strokeWidth="1.5" fill="none">
            <path
              d={`M${padLeft} ${padTop + bayH + 20}H${padLeft + bayW}M${padLeft} ${padTop + bayH + 14}V${padTop + bayH + 26}M${padLeft + bayW} ${padTop + bayH + 14}V${padTop + bayH + 26}M14 ${padTop}V${padTop + bayH}M8 ${padTop}H20M8 ${padTop + bayH}H20`}
            />
          </g>
          <g
            fontFamily="IBM Plex Sans, sans-serif"
            fontSize="13"
            fill="var(--ink-700)"
            textAnchor="middle"
          >
            <rect
              x={padLeft + bayW / 2 - 28}
              y={padTop + bayH + 12}
              width="56"
              height="16"
              fill="var(--surface)"
            />
            <text x={padLeft + bayW / 2} y={padTop + bayH + 25}>
              {lengthM.toFixed(1)} m
            </text>
            <rect
              x="0"
              y={padTop + bayH / 2 - 28}
              width="28"
              height="56"
              fill="var(--surface)"
            />
            <text transform={`translate(18 ${padTop + bayH / 2}) rotate(-90)`}>
              {widthM.toFixed(1)} m
            </text>
          </g>
        </svg>
      </div>

      {/* Vehicle fit assessment */}
      <ul className="space-y-1.5 text-xs">
        {vehicleTypes.length === 0 ? (
          <li className="text-ink-500">No vehicle types listed.</li>
        ) : (
          vehicleTypes.map((vt) => {
            const fit = evaluateVehicleFit(vt, lengthM, widthM);
            const isFit = fit === "Fits";
            return (
              <li
                key={vt}
                className="flex items-center justify-between gap-2 rounded-lg bg-ground px-2.5 py-1.5"
              >
                <span className="inline-flex items-center gap-1.5 font-medium text-ink-900">
                  <Car className="h-3.5 w-3.5 text-ink-500" strokeWidth={1.75} />
                  {formatVehicleType(vt)}
                </span>
                <span
                  className={`inline-flex items-center gap-1 font-medium ${
                    isFit ? "text-success-fg" : "text-pending-fg"
                  }`}
                >
                  {isFit ? (
                    <Check className="h-3.5 w-3.5" strokeWidth={1.75} />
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
