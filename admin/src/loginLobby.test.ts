import { describe, expect, it } from "vitest";
import {
  CAR_HALF_LENGTH,
  CAR_HALF_WIDTH,
  CAR_SLOTS,
  GATE_BROKEN_DURATION_MS,
  getCarMTV,
  pickLowestFreeSlot,
  resolveOwnSlot,
  sanitizeGateBreak,
  type LobbyMember,
} from "./utils/loginLobby";

describe("loginLobby slot allocation", () => {
  it("defines 10 distinct car colors starting with Yellow then Red", () => {
    expect(CAR_SLOTS).toHaveLength(10);
    expect(CAR_SLOTS[0].name).toBe("Yellow");
    expect(CAR_SLOTS[1].name).toBe("Red");
    expect(new Set(CAR_SLOTS.map((s) => s.color)).size).toBe(10);
  });

  it("assigns Yellow to first user, Red to second, and fills lowest free slot up to 10", () => {
    expect(pickLowestFreeSlot([])).toBe(0);
    expect(pickLowestFreeSlot([0])).toBe(1);
    expect(pickLowestFreeSlot([0, 1])).toBe(2);
    expect(pickLowestFreeSlot([0, 1, 2, 3])).toBe(4);
    expect(pickLowestFreeSlot([0, 1, 2, 3, 4])).toBe(5);
    expect(pickLowestFreeSlot([0, 1, 2, 3, 4, 5, 6, 7, 8])).toBe(9);
    expect(pickLowestFreeSlot([0, 1, 2, 3, 4, 5, 6, 7, 8, 9])).toBeNull();
  });

  it("recycles Yellow slot when Yellow leaves while Red stays on Red", () => {
    // Initially Yellow (A) and Red (B) are in the lobby
    const redMember: LobbyMember = { id: "user-b", slot: 1, joinedAt: 200 };

    // Red stays on slot 1 even after Yellow (user-a) leaves
    const redResolved = resolveOwnSlot("user-b", 200, 1, []);
    expect(redResolved).toEqual({ slot: 1, isFull: false });

    // Third user (user-c) joins and sees only Red (slot 1) -> gets Yellow (slot 0)!
    const thirdResolved = resolveOwnSlot("user-c", 300, 0, [redMember]);
    expect(thirdResolved).toEqual({ slot: 0, isFull: false });

    // Even if user-c initially had no slot, it still picks recycled Yellow (slot 0)
    expect(resolveOwnSlot("user-c", 300, null, [redMember])).toEqual({
      slot: 0,
      isFull: false,
    });
  });

  it("resolves simultaneous slot-0 claims deterministically by joinedAt then id", () => {
    const earlier: LobbyMember = { id: "a", slot: 0, joinedAt: 100 };
    const later: LobbyMember = { id: "b", slot: 0, joinedAt: 101 };

    expect(resolveOwnSlot("a", 100, 0, [later])).toEqual({
      slot: 0,
      isFull: false,
    });
    expect(resolveOwnSlot("b", 101, 0, [earlier])).toEqual({
      slot: 1,
      isFull: false,
    });

    // Exact same timestamp falls back to lexical id
    expect(
      resolveOwnSlot("alpha", 100, 0, [{ id: "beta", slot: 0, joinedAt: 100 }]),
    ).toEqual({ slot: 0, isFull: false });
    expect(
      resolveOwnSlot("beta", 100, 0, [{ id: "alpha", slot: 0, joinedAt: 100 }]),
    ).toEqual({ slot: 1, isFull: false });
  });

  it("reports lot full (solo fallback) when all 10 slots are taken", () => {
    const full: LobbyMember[] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9].map((slot) => ({
      id: `u-${slot}`,
      slot,
      joinedAt: slot + 1,
    }));
    expect(resolveOwnSlot("u-extra", 999, 0, full)).toEqual({
      slot: null,
      isFull: true,
    });
  });

  it("detects full-body OBB car collisions from every direction", () => {
    const up = -Math.PI / 2;

    // Front-to-back vertical overlap (distance 70 < 2 * 42 = 84)
    const rearHit = getCarMTV(600, 620, up, 600, 550, up);
    expect(rearHit).not.toBeNull();
    expect(rearHit!.overlap).toBeCloseTo(CAR_HALF_LENGTH * 2 - 70, 5);
    expect(rearHit!.uy).toBeCloseTo(1, 5);

    // Bumper-to-bumper exact clearance (85 > 84) -> no collision
    expect(getCarMTV(600, 635, up, 600, 550, up)).toBeNull();

    // Side-to-side vertical cars (distance 44 < 2 * 25 = 50)
    const sideHit = getCarMTV(644, 550, up, 600, 550, up);
    expect(sideHit).not.toBeNull();
    expect(sideHit!.overlap).toBeCloseTo(CAR_HALF_WIDTH * 2 - 44, 5);
    expect(sideHit!.ux).toBeCloseTo(1, 5);

    // Side-by-side clearance (52 > 50) -> no collision
    expect(getCarMTV(652, 550, up, 600, 550, up)).toBeNull();

    // T-bone: horizontal car nose hitting vertical car door (distance 60 < 42 + 25 = 67)
    const tBone = getCarMTV(540, 550, 0, 600, 550, up);
    expect(tBone).not.toBeNull();
    expect(tBone!.overlap).toBeCloseTo(CAR_HALF_LENGTH + CAR_HALF_WIDTH - 60, 5);
    expect(tBone!.ux).toBeCloseTo(-1, 5);

    // Diagonal / angled corner approach (from the user's screenshot!)
    const angledHit = getCarMTV(588, 616, -Math.PI / 2 + 0.25, 600, 550, up);
    expect(angledHit).not.toBeNull();
    expect(angledHit!.overlap).toBeGreaterThan(0);
  });

  it("sanitizes multiplayer gateBreak events and enforces a 60s window", () => {
    expect(GATE_BROKEN_DURATION_MS).toBe(60_000);
    const now = 1_700_000_000_000;

    // Valid break event keeps only allowlisted fields
    expect(
      sanitizeGateBreak(
        {
          id: "red-peer",
          slot: 1,
          brokenAt: now,
          brokenUntil: now + 60_000,
          email: "leak@example.com",
          password: "secret",
        },
        now,
      ),
    ).toEqual({
      id: "red-peer",
      slot: 1,
      brokenAt: now,
      brokenUntil: now + 60_000,
    });

    // Rejects expired, inverted, bad-slot, or non-finite payloads
    expect(
      sanitizeGateBreak(
        { id: "p", slot: 0, brokenAt: now - 70_000, brokenUntil: now - 1000 },
        now,
      ),
    ).toBeNull();
    expect(
      sanitizeGateBreak(
        { id: "p", slot: 0, brokenAt: now + 5000, brokenUntil: now + 4000 },
        now,
      ),
    ).toBeNull();
    expect(
      sanitizeGateBreak(
        { id: "p", slot: 10, brokenAt: now, brokenUntil: now + 10_000 },
        now,
      ),
    ).toBeNull();
    expect(
      sanitizeGateBreak(
        { id: "", slot: 0, brokenAt: now, brokenUntil: now + 10_000 },
        now,
      ),
    ).toBeNull();
    expect(
      sanitizeGateBreak(
        { id: "p", slot: 0, brokenAt: Number.NaN, brokenUntil: now + 10_000 },
        now,
      ),
    ).toBeNull();

    // Clamps far-future brokenUntil to 60s + small clock skew allowance
    const clamped = sanitizeGateBreak(
      { id: "p", slot: 2, brokenAt: now, brokenUntil: now + 999_999_999 },
      now,
    );
    expect(clamped?.brokenUntil).toBe(now + GATE_BROKEN_DURATION_MS + 10_000);
  });
});
