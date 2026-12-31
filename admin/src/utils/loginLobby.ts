import type { RealtimeChannel, SupabaseClient } from "@supabase/supabase-js";

export interface CarSlotSpec {
  slot: number;
  name: string;
  color: string;
  spawnX: number;
  spawnY: number;
  spawnAngle: number;
}

export const CAR_SLOTS: ReadonlyArray<CarSlotSpec> = [
  {
    slot: 0,
    name: "Yellow",
    color: "#F5B800",
    spawnX: 600,
    spawnY: 640,
    spawnAngle: -Math.PI / 2,
  },
  {
    slot: 1,
    name: "Red",
    color: "#FF5A5F",
    spawnX: 220,
    spawnY: 660,
    spawnAngle: -Math.PI / 2,
  },
  {
    slot: 2,
    name: "Teal",
    color: "#2EC4B6",
    spawnX: 100,
    spawnY: 660,
    spawnAngle: -Math.PI / 2,
  },
  {
    slot: 3,
    name: "Blue",
    color: "#5B8DEF",
    spawnX: 980,
    spawnY: 660,
    spawnAngle: -Math.PI / 2,
  },
  {
    slot: 4,
    name: "White",
    color: "#F2F3F7",
    spawnX: 1100,
    spawnY: 660,
    spawnAngle: -Math.PI / 2,
  },
  {
    slot: 5,
    name: "Orange",
    color: "#FF8C42",
    spawnX: 320,
    spawnY: 640,
    spawnAngle: -Math.PI / 2,
  },
  {
    slot: 6,
    name: "Purple",
    color: "#A855F7",
    spawnX: 880,
    spawnY: 640,
    spawnAngle: -Math.PI / 2,
  },
  {
    slot: 7,
    name: "Lime",
    color: "#84CC16",
    spawnX: 160,
    spawnY: 560,
    spawnAngle: -Math.PI / 2,
  },
  {
    slot: 8,
    name: "Pink",
    color: "#F472B6",
    spawnX: 1040,
    spawnY: 560,
    spawnAngle: -Math.PI / 2,
  },
  {
    slot: 9,
    name: "Cyan",
    color: "#22D3EE",
    spawnX: 500,
    spawnY: 640,
    spawnAngle: -Math.PI / 2,
  },
];

export const MAX_LOT_PLAYERS = CAR_SLOTS.length;
export const CAR_HALF_LENGTH = 42;
export const CAR_HALF_WIDTH = 25;
export const GATE_BROKEN_DURATION_MS = 60_000;
const GATE_BREAK_MAX_SKEW_MS = 10_000;
const CHANNEL_NAME = "sthavya-login-lot";
const BC_HEARTBEAT_MS = 2500;
const BC_STALE_MS = 7000;

export interface CollisionMTV {
  ux: number;
  uy: number;
  overlap: number;
}

/**
 * Exact Oriented Bounding Box (SAT) collision between two rotated cars.
 * Returns the minimum translation vector to push car A cleanly out of car B
 * from any angle (head-on, rear-end, side-swipe, T-bone, or corner clip).
 */
export function getCarMTV(
  ax: number,
  ay: number,
  aa: number,
  bx: number,
  by: number,
  ba: number,
  hl = CAR_HALF_LENGTH,
  hw = CAR_HALF_WIDTH,
): CollisionMTV | null {
  const ac = Math.cos(aa);
  const as = Math.sin(aa);
  const bc = Math.cos(ba);
  const bs = Math.sin(ba);

  const axes: ReadonlyArray<[number, number]> = [
    [ac, as],
    [-as, ac],
    [bc, bs],
    [-bs, bc],
  ];

  const dx = ax - bx;
  const dy = ay - by;
  let minOverlap = Infinity;
  let bestUx = 0;
  let bestUy = 0;

  for (const [axisX, axisY] of axes) {
    const ra =
      Math.abs(axisX * ac + axisY * as) * hl +
      Math.abs(axisX * -as + axisY * ac) * hw;
    const rb =
      Math.abs(axisX * bc + axisY * bs) * hl +
      Math.abs(axisX * -bs + axisY * bc) * hw;
    const dist = dx * axisX + dy * axisY;
    const overlap = ra + rb - Math.abs(dist);
    if (overlap <= 0) return null;

    if (overlap < minOverlap) {
      minOverlap = overlap;
      const sign = dist < 0 ? -1 : 1;
      bestUx = axisX * sign;
      bestUy = axisY * sign;
    }
  }

  return { ux: bestUx, uy: bestUy, overlap: minOverlap };
}

export interface LobbyMember {
  id: string;
  slot: number | null;
  joinedAt: number;
}

/** Strict allowlisted pose payload — NEVER include email, password, or input state. */
export interface CarPosePayload {
  id: string;
  slot: number;
  x: number;
  y: number;
  a: number;
  vx: number;
  vy: number;
  drifting?: boolean;
  boosting?: boolean;
  exiting?: boolean;
}

export interface HornPayload {
  id: string;
  slot: number;
}

export interface CelebratePayload {
  id: string;
  slot: number;
}

export interface BumpPayload {
  id: string;
  slot: number;
  targetId: string;
  ivx: number;
  ivy: number;
}

export interface GateBreakPayload {
  id: string;
  slot: number;
  brokenAt: number;
  brokenUntil: number;
}

export interface LoginLobbyCallbacks {
  onSlotChange: (slot: number | null, isFull: boolean) => void;
  onMembersChange: (members: LobbyMember[]) => void;
  onRemotePose: (pose: CarPosePayload) => void;
  onRemoteHorn: (horn: HornPayload) => void;
  onRemoteCelebrate: (event: CelebratePayload) => void;
  onRemoteBump?: (bump: BumpPayload) => void;
  onRemoteGateBreak?: (event: GateBreakPayload) => void;
  onRemoteLeave: (id: string) => void;
}

export interface LoginLobby {
  readonly id: string;
  publishPose: (pose: Omit<CarPosePayload, "id">) => void;
  publishHorn: (slot: number) => void;
  publishCelebrate: (slot: number) => void;
  publishBump?: (slot: number, targetId: string, ivx: number, ivy: number) => void;
  publishGateBreak?: (slot: number, brokenUntil: number) => void;
  destroy: () => void;
}

export function getCarSlot(slot: number): CarSlotSpec {
  return CAR_SLOTS[slot] ?? CAR_SLOTS[0];
}

export function pickLowestFreeSlot(takenSlots: Iterable<number>): number | null {
  const taken = new Set(takenSlots);
  for (let i = 0; i < MAX_LOT_PLAYERS; i++) {
    if (!taken.has(i)) return i;
  }
  return null;
}

/**
 * Deterministic slot assignment:
 * - First user gets slot 0 (Yellow).
 * - New users get the lowest unoccupied slot (1=Red, 2=Teal, 3=Blue, 4=White).
 * - If Yellow leaves while Red is present, the next newcomer gets Yellow (0),
 *   and Red keeps slot 1 without jumping cars.
 * - Simultaneous claims break ties by (joinedAt, id).
 */
export function resolveOwnSlot(
  selfId: string,
  selfJoinedAt: number,
  currentSlot: number | null,
  otherMembers: ReadonlyArray<LobbyMember>,
): { slot: number | null; isFull: boolean } {
  const validOthers = otherMembers.filter((m) => m.id !== selfId && m.slot !== null);

  if (currentSlot !== null) {
    const conflicts = validOthers.filter((m) => m.slot === currentSlot);
    if (conflicts.length === 0) {
      return { slot: currentSlot, isFull: false };
    }
    const wonTie = conflicts.every(
      (other) =>
        selfJoinedAt < other.joinedAt ||
        (selfJoinedAt === other.joinedAt && selfId.localeCompare(other.id) < 0),
    );
    if (wonTie) {
      return { slot: currentSlot, isFull: false };
    }
  }

  const taken = validOthers
    .map((m) => m.slot)
    .filter((s): s is number => s !== null && s >= 0 && s < MAX_LOT_PLAYERS);
  const next = pickLowestFreeSlot(taken);
  return { slot: next, isFull: next === null };
}

function createClientId(): string {
  if (typeof crypto !== "undefined" && typeof crypto.randomUUID === "function") {
    return crypto.randomUUID();
  }
  return `tab-${Date.now()}-${Math.random().toString(36).slice(2, 10)}`;
}

function isValidSlotNumber(value: unknown): value is number {
  return (
    typeof value === "number" &&
    Number.isInteger(value) &&
    value >= 0 &&
    value < MAX_LOT_PLAYERS
  );
}

function sanitizeMember(raw: unknown): LobbyMember | null {
  if (!raw || typeof raw !== "object") return null;
  const record = raw as Record<string, unknown>;
  if (typeof record.id !== "string" || !record.id) return null;
  const joinedAt =
    typeof record.joinedAt === "number" && Number.isFinite(record.joinedAt)
      ? record.joinedAt
      : Number.MAX_SAFE_INTEGER;
  const slot = isValidSlotNumber(record.slot) ? record.slot : null;
  return { id: record.id, slot, joinedAt };
}

function sanitizePose(raw: unknown): CarPosePayload | null {
  if (!raw || typeof raw !== "object") return null;
  const r = raw as Record<string, unknown>;
  if (typeof r.id !== "string" || !r.id || !isValidSlotNumber(r.slot)) return null;
  if (
    typeof r.x !== "number" ||
    typeof r.y !== "number" ||
    typeof r.a !== "number" ||
    typeof r.vx !== "number" ||
    typeof r.vy !== "number" ||
    !Number.isFinite(r.x) ||
    !Number.isFinite(r.y) ||
    !Number.isFinite(r.a) ||
    !Number.isFinite(r.vx) ||
    !Number.isFinite(r.vy)
  ) {
    return null;
  }
  return {
    id: r.id,
    slot: r.slot,
    x: r.x,
    y: r.y,
    a: r.a,
    vx: r.vx,
    vy: r.vy,
    drifting: Boolean(r.drifting),
    boosting: Boolean(r.boosting),
    exiting: Boolean(r.exiting),
  };
}

export function sanitizeGateBreak(
  raw: unknown,
  now = Date.now(),
): GateBreakPayload | null {
  if (!raw || typeof raw !== "object") return null;
  const r = raw as Record<string, unknown>;
  if (
    typeof r.id !== "string" ||
    !r.id ||
    !isValidSlotNumber(r.slot) ||
    typeof r.brokenAt !== "number" ||
    typeof r.brokenUntil !== "number" ||
    !Number.isFinite(r.brokenAt) ||
    !Number.isFinite(r.brokenUntil)
  ) {
    return null;
  }
  if (r.brokenUntil <= r.brokenAt || r.brokenUntil <= now) {
    return null;
  }
  const maxUntil = now + GATE_BROKEN_DURATION_MS + GATE_BREAK_MAX_SKEW_MS;
  const brokenUntil = Math.min(r.brokenUntil, maxUntil);
  const brokenAt = Math.min(r.brokenAt, brokenUntil - 1);
  return {
    id: r.id,
    slot: r.slot,
    brokenAt,
    brokenUntil,
  };
}

function clampImpulse(value: number): number {
  return Math.max(-450, Math.min(450, Math.round(value)));
}

function sanitizeBump(raw: unknown): BumpPayload | null {
  if (!raw || typeof raw !== "object") return null;
  const r = raw as Record<string, unknown>;
  if (
    typeof r.id !== "string" ||
    !r.id ||
    typeof r.targetId !== "string" ||
    !r.targetId ||
    !isValidSlotNumber(r.slot) ||
    typeof r.ivx !== "number" ||
    typeof r.ivy !== "number" ||
    !Number.isFinite(r.ivx) ||
    !Number.isFinite(r.ivy)
  ) {
    return null;
  }
  return {
    id: r.id,
    slot: r.slot,
    targetId: r.targetId,
    ivx: clampImpulse(r.ivx),
    ivy: clampImpulse(r.ivy),
  };
}

function createSupabaseLobby(
  client: SupabaseClient,
  callbacks: LoginLobbyCallbacks,
): LoginLobby {
  const id = createClientId();
  const joinedAt = Date.now();
  let currentSlot: number | null = 0;
  let lastKnownMembers = new Map<string, LobbyMember>();
  let destroyed = false;
  let subscribed = false;

  const channel: RealtimeChannel = client.channel(CHANNEL_NAME, {
    config: {
      presence: { key: id },
      broadcast: { self: false, ack: false },
    },
  });

  const syncMembers = () => {
    if (destroyed) return;
    const state = channel.presenceState();
    const collected = new Map<string, LobbyMember>();
    for (const entries of Object.values(state)) {
      if (!Array.isArray(entries)) continue;
      for (const entry of entries) {
        const member = sanitizeMember(entry);
        if (!member) continue;
        const prev = collected.get(member.id);
        if (!prev || member.joinedAt < prev.joinedAt) {
          collected.set(member.id, member);
        }
      }
    }

    const others = Array.from(collected.values()).filter((m) => m.id !== id);
    const resolved = resolveOwnSlot(id, joinedAt, currentSlot, others);
    const slotChanged = resolved.slot !== currentSlot;
    currentSlot = resolved.slot;

    // Detect departed peers
    for (const prevId of lastKnownMembers.keys()) {
      if (prevId !== id && !collected.has(prevId)) {
        callbacks.onRemoteLeave(prevId);
      }
    }

    collected.set(id, { id, slot: currentSlot, joinedAt });
    lastKnownMembers = collected;

    if (slotChanged) {
      callbacks.onSlotChange(currentSlot, resolved.isFull);
      if (subscribed) {
        void channel
          .track({ id, slot: currentSlot, joinedAt })
          .catch(() => {});
      }
    }

    callbacks.onMembersChange(Array.from(collected.values()));
  };

  channel
    .on("presence", { event: "sync" }, syncMembers)
    .on("broadcast", { event: "pose" }, ({ payload }) => {
      if (destroyed) return;
      const pose = sanitizePose(payload);
      if (pose && pose.id !== id) callbacks.onRemotePose(pose);
    })
    .on("broadcast", { event: "horn" }, ({ payload }) => {
      if (destroyed || !payload || typeof payload !== "object") return;
      const r = payload as Record<string, unknown>;
      if (typeof r.id === "string" && r.id !== id && isValidSlotNumber(r.slot)) {
        callbacks.onRemoteHorn({ id: r.id, slot: r.slot });
      }
    })
    .on("broadcast", { event: "celebrate" }, ({ payload }) => {
      if (destroyed || !payload || typeof payload !== "object") return;
      const r = payload as Record<string, unknown>;
      if (typeof r.id === "string" && r.id !== id && isValidSlotNumber(r.slot)) {
        callbacks.onRemoteCelebrate({ id: r.id, slot: r.slot });
      }
    })
    .on("broadcast", { event: "bump" }, ({ payload }) => {
      if (destroyed) return;
      const bump = sanitizeBump(payload);
      if (bump && bump.id !== id && bump.targetId === id) {
        callbacks.onRemoteBump?.(bump);
      }
    })
    .on("broadcast", { event: "gateBreak" }, ({ payload }) => {
      if (destroyed) return;
      const gateBreak = sanitizeGateBreak(payload);
      if (gateBreak && gateBreak.id !== id) {
        callbacks.onRemoteGateBreak?.(gateBreak);
      }
    })
    .subscribe((status) => {
      if (destroyed) return;
      if (status === "SUBSCRIBED") {
        subscribed = true;
        // Read any already-present peers before claiming initial slot
        syncMembers();
        void channel
          .track({ id, slot: currentSlot, joinedAt })
          .catch(() => {});
      }
    });

  const handleBeforeUnload = () => {
    void channel.untrack().catch(() => {});
  };
  window.addEventListener("beforeunload", handleBeforeUnload);

  return {
    id,
    publishPose(pose) {
      if (destroyed || !subscribed || currentSlot === null) return;
      const safe: CarPosePayload = {
        id,
        slot: currentSlot,
        x: Math.round(pose.x * 10) / 10,
        y: Math.round(pose.y * 10) / 10,
        a: Math.round(pose.a * 1000) / 1000,
        vx: Math.round(pose.vx * 10) / 10,
        vy: Math.round(pose.vy * 10) / 10,
        drifting: Boolean(pose.drifting),
        boosting: Boolean(pose.boosting),
        exiting: Boolean(pose.exiting),
      };
      void channel
        .send({ type: "broadcast", event: "pose", payload: safe })
        .catch(() => {});
    },
    publishHorn(slot) {
      if (destroyed || !subscribed || !isValidSlotNumber(slot)) return;
      void channel
        .send({ type: "broadcast", event: "horn", payload: { id, slot } })
        .catch(() => {});
    },
    publishCelebrate(slot) {
      if (destroyed || !subscribed || !isValidSlotNumber(slot)) return;
      void channel
        .send({ type: "broadcast", event: "celebrate", payload: { id, slot } })
        .catch(() => {});
    },
    publishBump(slot, targetId, ivx, ivy) {
      if (
        destroyed ||
        !subscribed ||
        !isValidSlotNumber(slot) ||
        !targetId ||
        targetId === id
      ) {
        return;
      }
      const safe: BumpPayload = {
        id,
        slot,
        targetId,
        ivx: clampImpulse(ivx),
        ivy: clampImpulse(ivy),
      };
      void channel
        .send({ type: "broadcast", event: "bump", payload: safe })
        .catch(() => {});
    },
    publishGateBreak(slot, brokenUntil) {
      if (
        destroyed ||
        !subscribed ||
        !isValidSlotNumber(slot) ||
        !Number.isFinite(brokenUntil)
      ) {
        return;
      }
      const now = Date.now();
      if (brokenUntil <= now) return;
      const safe = sanitizeGateBreak(
        { id, slot, brokenAt: now, brokenUntil },
        now,
      );
      if (!safe) return;
      void channel
        .send({ type: "broadcast", event: "gateBreak", payload: safe })
        .catch(() => {});
    },
    destroy() {
      if (destroyed) return;
      destroyed = true;
      window.removeEventListener("beforeunload", handleBeforeUnload);
      void channel.untrack().catch(() => {});
      void client.removeChannel(channel).catch(() => {});
    },
  };
}

function createBroadcastChannelLobby(
  callbacks: LoginLobbyCallbacks,
): LoginLobby {
  const id = createClientId();
  const joinedAt = Date.now();
  let currentSlot: number | null = 0;
  let destroyed = false;

  if (typeof BroadcastChannel === "undefined") {
    callbacks.onMembersChange([{ id, slot: 0, joinedAt }]);
    return {
      id,
      publishPose: () => {},
      publishHorn: () => {},
      publishCelebrate: () => {},
      destroy: () => {
        destroyed = true;
      },
    };
  }

  const bc = new BroadcastChannel(CHANNEL_NAME);
  const peers = new Map<string, { member: LobbyMember; lastSeen: number }>();

  const broadcastPresence = () => {
    if (destroyed) return;
    bc.postMessage({ type: "presence", id, slot: currentSlot, joinedAt });
  };

  const reconcile = () => {
    if (destroyed) return;
    const now = Date.now();
    for (const [peerId, entry] of peers.entries()) {
      if (now - entry.lastSeen > BC_STALE_MS) {
        peers.delete(peerId);
        callbacks.onRemoteLeave(peerId);
      }
    }

    const others = Array.from(peers.values()).map((p) => p.member);
    const resolved = resolveOwnSlot(id, joinedAt, currentSlot, others);
    const slotChanged = resolved.slot !== currentSlot;
    currentSlot = resolved.slot;

    if (slotChanged) {
      callbacks.onSlotChange(currentSlot, resolved.isFull);
      broadcastPresence();
    }

    callbacks.onMembersChange([{ id, slot: currentSlot, joinedAt }, ...others]);
  };

  bc.onmessage = (event: MessageEvent) => {
    if (destroyed) return;
    const data = event.data as Record<string, unknown> | null;
    if (!data || typeof data !== "object" || typeof data.id !== "string" || data.id === id) {
      return;
    }

    if (data.type === "presence") {
      const member = sanitizeMember(data);
      if (!member) return;
      const isNew = !peers.has(member.id);
      peers.set(member.id, { member, lastSeen: Date.now() });
      reconcile();
      if (isNew) broadcastPresence();
      return;
    }

    if (data.type === "leave") {
      if (peers.delete(data.id)) {
        callbacks.onRemoteLeave(data.id);
        reconcile();
      }
      return;
    }

    if (data.type === "pose") {
      const pose = sanitizePose(data);
      if (pose) callbacks.onRemotePose(pose);
      return;
    }

    if (data.type === "horn" && isValidSlotNumber(data.slot)) {
      callbacks.onRemoteHorn({ id: data.id, slot: data.slot });
      return;
    }

    if (data.type === "celebrate" && isValidSlotNumber(data.slot)) {
      callbacks.onRemoteCelebrate({ id: data.id, slot: data.slot });
      return;
    }

    if (data.type === "bump") {
      const bump = sanitizeBump(data);
      if (bump && bump.targetId === id) {
        callbacks.onRemoteBump?.(bump);
      }
      return;
    }

    if (data.type === "gateBreak") {
      const gateBreak = sanitizeGateBreak(data);
      if (gateBreak) {
        callbacks.onRemoteGateBreak?.(gateBreak);
      }
    }
  };

  // Announce presence immediately and listen for existing tabs
  broadcastPresence();
  reconcile();

  const heartbeat = window.setInterval(() => {
    broadcastPresence();
    reconcile();
  }, BC_HEARTBEAT_MS);

  const handleBeforeUnload = () => {
    bc.postMessage({ type: "leave", id });
  };
  window.addEventListener("beforeunload", handleBeforeUnload);

  return {
    id,
    publishPose(pose) {
      if (destroyed || currentSlot === null) return;
      const safe: CarPosePayload = {
        id,
        slot: currentSlot,
        x: Math.round(pose.x * 10) / 10,
        y: Math.round(pose.y * 10) / 10,
        a: Math.round(pose.a * 1000) / 1000,
        vx: Math.round(pose.vx * 10) / 10,
        vy: Math.round(pose.vy * 10) / 10,
        drifting: Boolean(pose.drifting),
        boosting: Boolean(pose.boosting),
        exiting: Boolean(pose.exiting),
      };
      bc.postMessage({ type: "pose", ...safe });
    },
    publishHorn(slot) {
      if (destroyed || !isValidSlotNumber(slot)) return;
      bc.postMessage({ type: "horn", id, slot });
    },
    publishCelebrate(slot) {
      if (destroyed || !isValidSlotNumber(slot)) return;
      bc.postMessage({ type: "celebrate", id, slot });
    },
    publishBump(slot, targetId, ivx, ivy) {
      if (destroyed || !isValidSlotNumber(slot) || !targetId || targetId === id) {
        return;
      }
      const safe: BumpPayload = {
        id,
        slot,
        targetId,
        ivx: clampImpulse(ivx),
        ivy: clampImpulse(ivy),
      };
      bc.postMessage({ type: "bump", ...safe });
    },
    publishGateBreak(slot, brokenUntil) {
      if (destroyed || !isValidSlotNumber(slot) || !Number.isFinite(brokenUntil)) {
        return;
      }
      const now = Date.now();
      if (brokenUntil <= now) return;
      const safe = sanitizeGateBreak(
        { id, slot, brokenAt: now, brokenUntil },
        now,
      );
      if (!safe) return;
      bc.postMessage({ type: "gateBreak", ...safe });
    },
    destroy() {
      if (destroyed) return;
      destroyed = true;
      window.clearInterval(heartbeat);
      window.removeEventListener("beforeunload", handleBeforeUnload);
      try {
        bc.postMessage({ type: "leave", id });
        bc.close();
      } catch {
        // Ignore close errors
      }
    },
  };
}

export function createLoginLobby(
  client: SupabaseClient | null,
  callbacks: LoginLobbyCallbacks,
): LoginLobby {
  if (client) {
    return createSupabaseLobby(client, callbacks);
  }
  return createBroadcastChannelLobby(callbacks);
}
