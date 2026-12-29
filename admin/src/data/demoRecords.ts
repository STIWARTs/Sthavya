import type { DemoBooking, DemoReport } from "../types";

export const initialDemoBookings: DemoBooking[] = [
  {
    id: "bbff20e3-410c-4d93-9b42-43e16fa10b41",
    listing: "DEMO Covered Bay — Civil Lines",
    vehicle: "SEDAN",
    amount_paise: 6000,
    status: "CONFIRMED",
  },
];

export const initialDemoReports: DemoReport[] = [
  {
    id: "rep-1",
    listing_title: "DEMO Covered Bay — Civil Lines",
    reason: "Opening hours need verification before peak weekend.",
    status: "OPEN",
  },
];
