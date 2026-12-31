import { describe, expect, it } from "vitest";
import { demoAdminListings } from "./api";
import { computeQualityFlags } from "./utils/qualityFlags";

describe("computeQualityFlags", () => {
  it("flags fewer than 2 photos on the single-photo demo listing", () => {
    const listing = demoAdminListings[0];
    const flags = computeQualityFlags(listing, [listing], {});
    expect(flags.some((f) => f.id === "few-photos")).toBe(true);
    expect(flags.some((f) => f.id === "no-document")).toBe(false);
  });

  it("flags missing document, empty description, short address, and missing bay size", () => {
    const bad = {
      ...demoAdminListings[0],
      id: "bad-1",
      documents: [],
      description: "   ",
      address_private: "abc",
      length_m: null,
      width_m: null,
      latitude: null,
      longitude: null,
    };
    const flags = computeQualityFlags(bad, [bad], {});
    const ids = flags.map((f) => f.id);
    expect(ids).toContain("no-document");
    expect(ids).toContain("empty-description");
    expect(ids).toContain("short-address");
    expect(ids).toContain("missing-bay-size");
    expect(ids).toContain("missing-pin");
  });

  it("flags possible duplicate by same owner and title", () => {
    const a = demoAdminListings[0];
    const b = { ...a, id: "dup-2", latitude: 21.3, longitude: 81.7 };
    const flags = computeQualityFlags(a, [a, b], {});
    expect(flags.some((f) => f.id === "possible-duplicate")).toBe(true);
  });
});
