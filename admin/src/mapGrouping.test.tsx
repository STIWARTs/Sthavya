import { render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { demoAdminListings } from "./api";
import {
  groupListingsByPoint,
  MISSING_KEY_MESSAGE,
} from "./components/GoogleMapView";

afterEach(() => {
  vi.unstubAllEnvs();
  vi.resetModules();
});

describe("groupListingsByPoint", () => {
  it("groups listings at the same coordinates and picks highest-priority status", () => {
    const a = { ...demoAdminListings[0], id: "a", status: "APPROVED" as const };
    const b = { ...demoAdminListings[0], id: "b", status: "PENDING" as const };
    const noPin = {
      ...demoAdminListings[0],
      id: "c",
      latitude: null,
      longitude: null,
    };

    const { groups, missingCount } = groupListingsByPoint([a, b, noPin]);
    expect(groups).toHaveLength(1);
    expect(groups[0].listings).toHaveLength(2);
    expect(groups[0].primaryStatus).toBe("PENDING");
    expect(missingCount).toBe(1);
  });
});

describe("MapPage without API key", () => {
  it("shows missing-key message without crashing and keeps the list usable", async () => {
    vi.stubEnv("VITE_GOOGLE_MAPS_API_KEY", "");
    vi.resetModules();
    const { MapPage } = await import("./components/MapPage");

    const listing = demoAdminListings[0];
    render(<MapPage listings={[listing]} onReviewListing={vi.fn()} />);

    expect(screen.getByText(MISSING_KEY_MESSAGE)).toBeInTheDocument();
    expect(
      screen.getByText("DEMO Covered Bay — Civil Lines"),
    ).toBeInTheDocument();
  });
});
