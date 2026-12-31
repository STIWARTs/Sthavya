export interface VehicleDimensions {
  lengthM: number;
  widthM: number;
  heightM: number;
}

/**
 * Single source of truth for approximate vehicle sizes (in metres),
 * per ADMIN_REDESIGN.md §11.
 */
export const VEHICLE_DIMENSIONS: Record<string, VehicleDimensions> = {
  TWO_WHEELER: { lengthM: 2.0, widthM: 0.8, heightM: 1.2 },
  HATCHBACK: { lengthM: 3.8, widthM: 1.7, heightM: 1.5 },
  SEDAN: { lengthM: 4.5, widthM: 1.75, heightM: 1.45 },
  SUV: { lengthM: 4.6, widthM: 1.9, heightM: 1.75 },
};

export type BayFitVerdict =
  | "Fits"
  | "Tight"
  | "Does not fit"
  | "Not enough data";

/**
 * §11 fit rules:
 * - "Not enough data" if vehicle type or bay dimensions are missing/invalid
 * - "Does not fit" if the car is larger than the bay
 * - "Fits" if spare width >= 0.6 m and spare length >= 0.5 m
 * - "Tight" otherwise
 */
export function evaluateVehicleFit(
  vehicleType: string,
  bayLengthM: number | null,
  bayWidthM: number | null,
): BayFitVerdict {
  if (
    bayLengthM == null ||
    bayWidthM == null ||
    bayLengthM <= 0 ||
    bayWidthM <= 0
  ) {
    return "Not enough data";
  }
  const spec = VEHICLE_DIMENSIONS[vehicleType];
  if (!spec) return "Not enough data";

  const spareLength = bayLengthM - spec.lengthM;
  const spareWidth = bayWidthM - spec.widthM;

  if (spareLength < -1e-6 || spareWidth < -1e-6) {
    return "Does not fit";
  }
  if (spareLength >= 0.5 - 1e-6 && spareWidth >= 0.6 - 1e-6) {
    return "Fits";
  }
  return "Tight";
}
