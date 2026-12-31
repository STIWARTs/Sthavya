import { useEffect, useRef, useState } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";
import { ChevronRight, Eye, EyeOff, Timer, X, Zap } from "lucide-react";
import {
  CAR_SLOTS,
  GATE_BROKEN_DURATION_MS,
  createLoginLobby,
  getCarMTV,
  getCarSlot,
  type CarPosePayload,
  type LoginLobby,
  type LoginLobbyCallbacks,
} from "../utils/loginLobby";

const W = 1200;
const H = 750;
const MOBILE_BREAKPOINT = 800;
const POSE_INTERVAL_MS = 50;

export const BOOSTER_POSITIONS: ReadonlyArray<readonly [number, number]> = [
  [470, 200],
  [730, 200],
  [68, 260],
  [1132, 260],
  [220, 495],
  [455, 510],
  [745, 510],
  [980, 495],
  [365, 685],
  [835, 685],
];
export const BOOSTER_COUNT = 5;
export const BOOST_DURATION_SEC = 3.2;
export const ADMIN_LOGO_SRC = "/Sthavya_Logo_Transparent.png";
export const GATE_BREAK_STORAGE_KEY = "sthavya_login_gate_break";

interface StoredGateBreak {
  brokenUntil: number;
  breakerSlot: number | null;
}

function readStoredGateBreak(now = Date.now()): StoredGateBreak | null {
  try {
    if (typeof window === "undefined" || !window.localStorage) return null;
    const raw = window.localStorage.getItem(GATE_BREAK_STORAGE_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as Record<string, unknown>;
    const brokenUntil =
      typeof parsed?.brokenUntil === "number" && Number.isFinite(parsed.brokenUntil)
        ? parsed.brokenUntil
        : 0;
    if (brokenUntil <= now) {
      window.localStorage.removeItem(GATE_BREAK_STORAGE_KEY);
      return null;
    }
    const maxUntil = now + GATE_BROKEN_DURATION_MS + 10_000;
    const clampedUntil = Math.min(brokenUntil, maxUntil);
    const rawSlot = parsed?.breakerSlot;
    const breakerSlot =
      typeof rawSlot === "number" &&
      Number.isInteger(rawSlot) &&
      rawSlot >= 0 &&
      rawSlot < CAR_SLOTS.length
        ? rawSlot
        : null;
    return { brokenUntil: clampedUntil, breakerSlot };
  } catch {
    return null;
  }
}

function writeStoredGateBreak(
  brokenUntil: number,
  breakerSlot: number | null,
): void {
  try {
    if (typeof window === "undefined" || !window.localStorage) return;
    window.localStorage.setItem(
      GATE_BREAK_STORAGE_KEY,
      JSON.stringify({ brokenUntil, breakerSlot }),
    );
  } catch {
    // Ignore storage errors (private mode / disabled storage)
  }
}

function clearStoredGateBreak(): void {
  try {
    if (typeof window === "undefined" || !window.localStorage) return;
    window.localStorage.removeItem(GATE_BREAK_STORAGE_KEY);
  } catch {
    // Ignore storage errors
  }
}

function getShortcutCredentials(): { email: string; password: string } | null {
  const email = import.meta.env.VITE_DEMO_ADMIN_EMAIL?.trim() ?? "";
  const password = import.meta.env.VITE_DEMO_ADMIN_PASSWORD ?? "";
  if (!email || !password) return null;
  return { email, password };
}

interface CarState {
  x: number;
  y: number;
  a: number;
  vx: number;
  vy: number;
}

interface RemoteCarState {
  id: string;
  slot: number;
  x: number;
  y: number;
  a: number;
  tx: number;
  ty: number;
  ta: number;
  vx: number;
  vy: number;
  drifting: boolean;
  boosting: boolean;
  exiting: boolean;
  hornRing: number;
}

interface Booster {
  x: number;
  y: number;
  got?: 1;
}

interface SmashParticle {
  x: number;
  y: number;
  vx: number;
  vy: number;
  rot: number;
  vr: number;
  w: number;
  h: number;
  c: string;
  life: number;
}

interface FlameParticle {
  x: number;
  y: number;
  vx: number;
  vy: number;
  r: number;
  c: string;
  life: number;
  maxLife: number;
}

type BoostPhase = "locked" | "ready" | "active";

interface Cone {
  x: number;
  y: number;
  vx: number;
  vy: number;
}

interface Confetti {
  x: number;
  y: number;
  vx: number;
  vy: number;
  c: string;
}

interface Bay {
  x: number;
  y: number;
  i: HTMLInputElement;
  n: string;
}

export interface AdminLoginPageProps {
  signIn: (email: string, password: string) => Promise<boolean>;
  onSuccess: () => void;
  lobbyClient?: SupabaseClient | null;
  lobbyFactory?: (
    client: SupabaseClient | null,
    callbacks: LoginLobbyCallbacks,
  ) => LoginLobby;
}

const inputBaseStyle: React.CSSProperties = {
  display: "block",
  boxSizing: "border-box",
  width: "100%",
  marginTop: 4,
  padding: 12,
  border: "1px solid #becbd6",
  borderRadius: 7,
  fontSize: 16,
  backgroundColor: "#fff",
  color: "#16283d",
};

const displayFont =
  '"Bricolage Grotesque Variable", "BarlowSemiCondensed", system-ui, sans-serif';
const signFont =
  '"BarlowSemiCondensed", "Bricolage Grotesque Variable", system-ui, sans-serif';
const bodyFont = '"Figtree Variable", "Hind", system-ui, sans-serif';

const kbdStyle: React.CSSProperties = {
  display: "inline-flex",
  alignItems: "center",
  justifyContent: "center",
  minWidth: 20,
  height: 20,
  padding: "0 5px",
  borderRadius: 5,
  border: "1px solid rgba(185,194,232,.32)",
  borderBottomWidth: 2,
  borderBottomColor: "rgba(9,15,28,.9)",
  background: "linear-gradient(180deg, #213457 0%, #162440 100%)",
  color: "#FFFFFF",
  fontFamily: signFont,
  fontSize: 11,
  fontWeight: 700,
  letterSpacing: "0.02em",
  lineHeight: 1,
  boxShadow: "0 2px 0 rgba(0,0,0,.45)",
};

const eyeButtonStyle: React.CSSProperties = {
  position: "absolute",
  right: 6,
  top: "50%",
  transform: "translateY(-50%)",
  width: 34,
  height: 34,
  display: "inline-flex",
  alignItems: "center",
  justifyContent: "center",
  border: 0,
  borderRadius: 7,
  background: "transparent",
  color: "#16283d",
  cursor: "pointer",
  padding: 0,
};

function useIsNarrowViewport(): boolean {
  const [isNarrow, setIsNarrow] = useState(() =>
    typeof window !== "undefined" ? window.innerWidth < MOBILE_BREAKPOINT : false,
  );

  useEffect(() => {
    const handleResize = () => {
      setIsNarrow(window.innerWidth < MOBILE_BREAKPOINT);
    };
    handleResize();
    window.addEventListener("resize", handleResize);
    return () => {
      window.removeEventListener("resize", handleResize);
    };
  }, []);

  return isNarrow;
}

function MobileStackedLogin({ signIn, onSuccess }: AdminLoginPageProps) {
  const emailRef = useRef<HTMLInputElement>(null);
  const passwordRef = useRef<HTMLInputElement>(null);
  const redirectTimerRef = useRef<number | null>(null);
  const mountedRef = useRef(true);

  const [showPassword, setShowPassword] = useState(false);
  const [status, setStatus] = useState<string | null>(null);
  const [isError, setIsError] = useState(false);
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    mountedRef.current = true;
    return () => {
      mountedRef.current = false;
      if (redirectTimerRef.current !== null) {
        window.clearTimeout(redirectTimerRef.current);
        redirectTimerRef.current = null;
      }
    };
  }, []);

  async function handleSubmit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const emailEl = emailRef.current;
    const passwordEl = passwordRef.current;
    if (!emailEl || !passwordEl || submitting) return;

    const email = emailEl.value;
    const password = passwordEl.value;
    if (!email || !emailEl.checkValidity() || password.length < 6) {
      setIsError(true);
      setStatus("Enter a valid email and a password of 6+ characters");
      return;
    }

    setSubmitting(true);
    setIsError(false);
    setStatus("Checking your pass…");

    try {
      const ok = await signIn(email, password);
      if (!mountedRef.current) return;
      if (!ok) {
        setIsError(true);
        setStatus("Wrong email or password");
        setSubmitting(false);
        return;
      }
      setIsError(false);
      setStatus("Gate open. Welcome, admin!");
      redirectTimerRef.current = window.setTimeout(() => {
        if (mountedRef.current) onSuccess();
      }, 1000);
    } catch {
      if (!mountedRef.current) return;
      setIsError(true);
      setStatus("Could not reach the server");
      setSubmitting(false);
    }
  }

  return (
    <div
      className="sthavya-login-mobile"
      style={{
        minHeight: "100vh",
        backgroundColor: "#14253a",
        fontFamily: '"Inter", system-ui, sans-serif',
        color: "#fff",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        padding: 24,
      }}
    >
      <div className="sthavya-login-panel" style={{ width: "100%", maxWidth: 400 }}>
        <h1
          style={{
            margin: 0,
            textAlign: "center",
            fontSize: 34,
            fontWeight: 700,
            letterSpacing: "0.01em",
            fontFamily: '"Plus Jakarta Sans", "Inter", system-ui, sans-serif',
          }}
        >
          STHAVYA ADMIN
        </h1>
        <p
          style={{
            margin: "6px 0 28px",
            textAlign: "center",
            fontSize: 16,
            color: "#B9C2E8",
          }}
        >
          Sign in to open the dashboard.
        </p>

        <form onSubmit={handleSubmit} noValidate style={{ display: "grid", gap: 18 }}>
          <label style={{ fontWeight: 700, display: "block" }}>
            Email
            <input
              ref={emailRef}
              type="email"
              name="email"
              autoComplete="username"
              required
              className="sthavya-drive-input sthavya-login-input"
              style={inputBaseStyle}
            />
          </label>

          <label style={{ fontWeight: 700, display: "block" }}>
            Password
            <div style={{ position: "relative", marginTop: 4 }}>
              <input
                ref={passwordRef}
                type={showPassword ? "text" : "password"}
                name="password"
                autoComplete="current-password"
                className="sthavya-drive-input sthavya-login-input"
                style={{ ...inputBaseStyle, marginTop: 0, paddingRight: 44 }}
              />
              <button
                type="button"
                aria-label={showPassword ? "Hide password" : "Show password"}
                aria-pressed={showPassword}
                onMouseDown={(e) => e.preventDefault()}
                onClick={() => setShowPassword((v) => !v)}
                style={eyeButtonStyle}
              >
                {showPassword ? <EyeOff size={20} strokeWidth={2} /> : <Eye size={20} strokeWidth={2} />}
              </button>
            </div>
          </label>

          {status && (
            <div
              role="status"
              aria-live="polite"
              style={{
                textAlign: "center",
                fontSize: 16,
                fontWeight: 700,
                color: isError ? "#FFD66B" : "#5BC99B",
              }}
            >
              {status}
            </div>
          )}

          <button
            type="submit"
            disabled={submitting}
            className="sthavya-login-submit"
            style={{
              width: "100%",
              padding: 12,
              border: 0,
              borderRadius: 7,
              backgroundColor: "#E8B83E",
              color: "#14253A",
              fontWeight: 700,
              fontSize: 16,
              cursor: submitting ? "wait" : "pointer",
              opacity: submitting ? 0.75 : 1,
            }}
          >
            {submitting ? "Signing in…" : "Sign in"}
          </button>
        </form>
      </div>
    </div>
  );
}

function DriveLoginCanvas({
  signIn,
  onSuccess,
  lobbyClient = null,
  lobbyFactory = createLoginLobby,
}: AdminLoginPageProps) {
  const stageRef = useRef<HTMLDivElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const emailRef = useRef<HTMLInputElement>(null);
  const passwordRef = useRef<HTMLInputElement>(null);
  const formRef = useRef<HTMLFormElement>(null);
  const msgRef = useRef<HTMLDivElement>(null);

  const signInRef = useRef(signIn);
  const onSuccessRef = useRef(onSuccess);
  const lobbyClientRef = useRef(lobbyClient);
  const lobbyFactoryRef = useRef(lobbyFactory);
  signInRef.current = signIn;
  onSuccessRef.current = onSuccess;
  lobbyClientRef.current = lobbyClient;
  lobbyFactoryRef.current = lobbyFactory;

  const [showPassword, setShowPassword] = useState(false);
  const [showManualBays, setShowManualBays] = useState(false);
  const [showHowToPlay, setShowHowToPlay] = useState(true);
  const [boostUi, setBoostUi] = useState<{
    collected: number;
    phase: BoostPhase;
  }>({ collected: 0, phase: "locked" });
  const [gateTimerUi, setGateTimerUi] = useState<{
    secondsLeft: number;
    ratio: number;
    breakerName: string | null;
  } | null>(null);
  const triggerBoostRef = useRef<() => void>(() => {});
  const showManualBaysRef = useRef(false);
  const hasToggledHatchRef = useRef(false);
  const hatchFeedbackRef = useRef<(open: boolean) => void>(() => {});
  showManualBaysRef.current = showManualBays;

  useEffect(() => {
    if (!hasToggledHatchRef.current) return;
    hatchFeedbackRef.current(showManualBays);
  }, [showManualBays]);

  useEffect(() => {
    const stage = stageRef.current;
    const cv = canvasRef.current;
    const E = emailRef.current;
    const P = passwordRef.current;
    const form = formRef.current;
    const msg = msgRef.current;
    if (!stage || !cv || !E || !P || !form || !msg) return;

    const g = cv.getContext("2d");
    let vw = window.innerWidth;
    let vh = window.innerHeight;
    let scale = Math.min(vw / W, vh / H);
    let offsetX = (vw - W * scale) / 2;
    let offsetY = (vh - H * scale) / 2;

    const fit = () => {
      vw = window.innerWidth;
      vh = window.innerHeight;
      scale = Math.min(vw / W, vh / H);
      offsetX = (vw - W * scale) / 2;
      offsetY = (vh - H * scale) / 2;
      cv.width = vw;
      cv.height = vh;
      stage.style.transform = `scale(${scale}) translate(-50%,-50%)`;
    };
    window.addEventListener("resize", fit);
    fit();

    const calm =
      typeof window.matchMedia === "function"
        ? window.matchMedia("(prefers-reduced-motion:reduce)").matches
        : false;

    const SKID_PAD_X = 600;
    const SKID_PAD_Y = 300;
    const skid = document.createElement("canvas");
    skid.width = W + SKID_PAD_X * 2;
    skid.height = H + SKID_PAD_Y * 2;
    const sk = skid.getContext("2d");

    const logoImg = new Image();
    logoImg.src = ADMIN_LOGO_SRC;

    const BAYS: Bay[] = [
      { x: 120, y: 140, i: E, n: "① EMAIL" },
      { x: 780, y: 140, i: P, n: "② PASSWORD" },
    ];

    let mounted = true;
    let rafId = 0;
    let redirectTimer: number | null = null;
    const chimeTimers: number[] = [];
    let ac: AudioContext | null = null;

    let mySlot = 0;
    let lotFull = false;
    let hasMoved = false;
    let isAuthAutoDriving = false;
    let ownHornRing = 0;
    let remoteGateOpenUntil = 0;
    let tempMsgUntil = 0;
    let lastOwnMsg = showManualBaysRef.current
      ? "Drive into a bay to type, or just click a field"
      : "Collect 5 orbs, press Shift, smash the gate";
    let lastPoseSentAt = 0;
    let lastBumpFeedbackAt = 0;
    let lastSentMoving = false;
    let knownMemberIds = new Set<string>();
    const remoteCars = new Map<string, RemoteCarState>();

    let car: CarState = {
      x: CAR_SLOTS[0].spawnX,
      y: CAR_SLOTS[0].spawnY,
      a: CAR_SLOTS[0].spawnAngle,
      vx: 0,
      vy: 0,
    };
    let path: Array<[number, number]> = [];
    let gate: "closed" | "checking" | "open" = "closed";
    let arm = 0;
    let shake = 0;
    let done = false;
    let bay: Bay | null = null;
    let boosters: Booster[] = [];
    let boostersCollected = 0;
    let boostFuel = 0;
    let boostReady = false;
    let boosting = false;
    let lastUiCollected = -1;
    let lastUiPhase: BoostPhase | null = null;
    const storedBreak = readStoredGateBreak(Date.now());
    let gateBrokenUntil = storedBreak?.brokenUntil ?? 0;
    let gateBreakerSlot: number | null = storedBreak?.breakerSlot ?? null;
    let gateBreakWasActive = storedBreak !== null;
    let gateSmashGraceUntil = 0;
    let lastGateSecShown = -1;
    let cones: Cone[] = [];
    let conf: Confetti[] = [];
    let smashParticles: SmashParticle[] = [];
    let boostFlames: FlameParticle[] = [];
    let keys: Record<string, 1> = {};

    const syncBoostUi = () => {
      const phase: BoostPhase = boosting
        ? "active"
        : boostReady
          ? "ready"
          : "locked";
      if (lastUiCollected !== boostersCollected || lastUiPhase !== phase) {
        lastUiCollected = boostersCollected;
        lastUiPhase = phase;
        setBoostUi({ collected: boostersCollected, phase });
      }
    };

    const syncGateTimerUi = (wallNow: number) => {
      if (gateBrokenUntil > wallNow) {
        const msLeft = gateBrokenUntil - wallNow;
        const secondsLeft = Math.max(1, Math.ceil(msLeft / 1000));
        if (secondsLeft !== lastGateSecShown) {
          lastGateSecShown = secondsLeft;
          setGateTimerUi({
            secondsLeft,
            ratio: Math.max(0, Math.min(1, msLeft / GATE_BROKEN_DURATION_MS)),
            breakerName:
              gateBreakerSlot !== null ? getCarSlot(gateBreakerSlot).name : null,
          });
        }
      } else if (lastGateSecShown !== -1) {
        lastGateSecShown = -1;
        setGateTimerUi(null);
      }
    };

    const respawnBoosters = () => {
      boosters = BOOSTER_POSITIONS.map(([x, y]) => ({ x, y }));
      boostersCollected = 0;
      boostFuel = 0;
      boostReady = false;
      boosting = false;
      syncBoostUi();
    };

    const say = (t: string) => {
      lastOwnMsg = t;
      tempMsgUntil = 0;
      msg.textContent = t;
    };

    const sayTemp = (t: string, durationMs = 3500) => {
      msg.textContent = t;
      tempMsgUntil = performance.now() + durationMs;
    };

    const scheduleChime = (fn: () => void, ms: number) => {
      const id = window.setTimeout(() => {
        if (mounted) fn();
      }, ms);
      chimeTimers.push(id);
    };

    const beep = (f: number, d = 0.12, gain = 0.05) => {
      try {
        const AudioCtx =
          window.AudioContext ||
          (window as unknown as { webkitAudioContext?: typeof AudioContext })
            .webkitAudioContext;
        if (!AudioCtx) return;
        ac = ac || new AudioCtx();
        const o = ac.createOscillator();
        const v = ac.createGain();
        o.type = "square";
        o.frequency.value = f;
        v.gain.value = gain;
        o.connect(v).connect(ac.destination);
        o.start();
        o.stop(ac.currentTime + d);
      } catch {
        // Ignore audio errors when autoplay is blocked
      }
    };

    const spawnConfetti = (accentColor?: string) => {
      if (calm) return;
      const palette = accentColor
        ? [accentColor, "#E8B83E", "#5BC99B", "#FFFFFF"]
        : ["#E8B83E", "#5BC99B", "#FF7A59", "#5B8DEF"];
      for (let i = 0; i < 160; i++) {
        conf.push({
          x: 600,
          y: 270,
          vx: (Math.random() - 0.5) * 700,
          vy: -Math.random() * 500,
          c: palette[i % palette.length],
        });
      }
    };

    const spawnSmashDebris = () => {
      if (calm) return;
      const colors = ["#FFFFFF", "#FF4D4F", "#E8B83E", "#FF9F1C", "#00D4FF"];
      for (let i = 0; i < 42; i++) {
        const isSpark = i >= 24;
        smashParticles.push({
          x: 545 + Math.random() * 110,
          y: 258 + Math.random() * 20,
          vx: (Math.random() - 0.5) * (isSpark ? 680 : 420),
          vy: -120 - Math.random() * (isSpark ? 380 : 280),
          rot: Math.random() * Math.PI * 2,
          vr: (Math.random() - 0.5) * 14,
          w: isSpark ? 6 : 12 + Math.random() * 16,
          h: isSpark ? 4 : 6 + Math.random() * 7,
          c: colors[i % colors.length],
          life: isSpark ? 0.65 + Math.random() * 0.35 : 1.1 + Math.random() * 0.5,
        });
      }
    };

    const spawnBoostFlame = (x: number, y: number, a: number) => {
      if (calm) return;
      const c = Math.cos(a);
      const s = Math.sin(a);
      for (const o of [-11, 11]) {
        const px = x - c * 44 - s * o;
        const py = y - s * 44 + c * o;
        boostFlames.push({
          x: px,
          y: py,
          vx: -c * (150 + Math.random() * 120) + (Math.random() - 0.5) * 55,
          vy: -s * (150 + Math.random() * 120) + (Math.random() - 0.5) * 55,
          r: 6 + Math.random() * 6,
          c: Math.random() > 0.35 ? "#00D4FF" : "#FF9F1C",
          life: 0.24 + Math.random() * 0.14,
          maxLife: 0.38,
        });
      }
    };

    const clearTimers = () => {
      if (redirectTimer !== null) {
        window.clearTimeout(redirectTimer);
        redirectTimer = null;
      }
      while (chimeTimers.length > 0) {
        const id = chimeTimers.pop();
        if (id !== undefined) window.clearTimeout(id);
      }
    };

    let lobby: LoginLobby | null = null;

    const sendPoseNow = (
      drifting = false,
      exiting = false,
      isBoosting = boosting,
    ) => {
      if (!lobby || lotFull) return;
      lobby.publishPose({
        slot: mySlot,
        x: car.x,
        y: car.y,
        a: car.a,
        vx: car.vx,
        vy: car.vy,
        drifting,
        boosting: isBoosting,
        exiting,
      });
    };

    lobby = lobbyFactoryRef.current(lobbyClientRef.current, {
      onSlotChange(slot, isFull) {
        if (!mounted) return;
        lotFull = isFull;
        if (slot !== null) {
          const previousSlot = mySlot;
          mySlot = slot;
          if (slot !== previousSlot && !hasMoved && gate === "closed" && !done) {
            const spec = getCarSlot(slot);
            car = {
              x: spec.spawnX,
              y: spec.spawnY,
              a: spec.spawnAngle,
              vx: 0,
              vy: 0,
            };
          }
          // Remove any ghost remote entry claiming our new slot
          for (const [peerId, r] of remoteCars.entries()) {
            if (r.slot === slot) remoteCars.delete(peerId);
          }
          sendPoseNow(false, gate === "open");
        }
      },
      onMembersChange(members) {
        if (!mounted) return;
        const nextIds = new Set(members.map((m) => m.id));
        let sawNewPeer = false;
        for (const m of members) {
          if (m.id !== lobby?.id && !knownMemberIds.has(m.id)) {
            sawNewPeer = true;
          }
          // Ensure online peer slots are mirrored even before first pose packet
          if (m.id !== lobby?.id && m.slot !== null && !remoteCars.has(m.id)) {
            const spec = getCarSlot(m.slot);
            remoteCars.set(m.id, {
              id: m.id,
              slot: m.slot,
              x: spec.spawnX,
              y: spec.spawnY,
              a: spec.spawnAngle,
              tx: spec.spawnX,
              ty: spec.spawnY,
              ta: spec.spawnAngle,
              vx: 0,
              vy: 0,
              drifting: false,
              boosting: false,
              exiting: false,
              hornRing: 0,
            });
          } else if (m.id !== lobby?.id && m.slot !== null) {
            const existing = remoteCars.get(m.id);
            if (existing) existing.slot = m.slot;
          }
        }
        knownMemberIds = nextIds;
        if (sawNewPeer) {
          sendPoseNow(false, gate === "open", boosting);
          if (gateBrokenUntil > Date.now()) {
            lobby?.publishGateBreak?.(
              gateBreakerSlot ?? mySlot,
              gateBrokenUntil,
            );
          }
        }
      },
      onRemotePose(pose: CarPosePayload) {
        if (!mounted || pose.id === lobby?.id) return;
        const existing = remoteCars.get(pose.id);
        if (!existing) {
          remoteCars.set(pose.id, {
            id: pose.id,
            slot: pose.slot,
            x: pose.x,
            y: pose.y,
            a: pose.a,
            tx: pose.x,
            ty: pose.y,
            ta: pose.a,
            vx: pose.vx,
            vy: pose.vy,
            drifting: Boolean(pose.drifting),
            boosting: Boolean(pose.boosting),
            exiting: Boolean(pose.exiting),
            hornRing: 0,
          });
          return;
        }
        existing.slot = pose.slot;
        existing.tx = pose.x;
        existing.ty = pose.y;
        existing.ta = pose.a;
        existing.vx = pose.vx;
        existing.vy = pose.vy;
        existing.drifting = Boolean(pose.drifting);
        existing.boosting = Boolean(pose.boosting);
        existing.exiting = Boolean(pose.exiting);
      },
      onRemoteHorn(horn) {
        if (!mounted || horn.id === lobby?.id) return;
        const existing = remoteCars.get(horn.id);
        if (existing) existing.hornRing = 1;
        beep(310, 0.22, 0.025);
        scheduleChime(() => beep(390, 0.22, 0.025), 90);
      },
      onRemoteCelebrate(event) {
        if (!mounted || event.id === lobby?.id) return;
        const spec = getCarSlot(event.slot);
        // Open barrier visually for the celebrating peer WITHOUT unlocking local gate/session
        remoteGateOpenUntil = performance.now() + 2600;
        spawnConfetti(spec.color);
        beep(587, 0.12, 0.035);
        scheduleChime(() => beep(880, 0.22, 0.035), 140);
        sayTemp(`${spec.name} car entered the dashboard! 🎉`, 3500);
        const existing = remoteCars.get(event.id);
        if (existing) existing.exiting = true;
      },
      onRemoteLeave(peerId) {
        if (!mounted) return;
        remoteCars.delete(peerId);
      },
      onRemoteBump(bump) {
        if (!mounted || gate !== "closed" || done) return;
        // Apply playful knockback impulse when another player bumps into us
        if (path.length === 0) {
          car.vx += bump.ivx * 0.65;
          car.vy += bump.ivy * 0.65;
          const now = performance.now();
          if (now - lastBumpFeedbackAt > 350) {
            lastBumpFeedbackAt = now;
            shake = calm ? 0 : 6;
            beep(115, 0.08, 0.04);
          }
        }
      },
      onRemoteGateBreak(event) {
        if (!mounted) return;
        const wallNow = Date.now();
        if (event.brokenUntil <= wallNow || event.brokenUntil <= gateBrokenUntil) {
          return;
        }
        const wasAlreadyBroken = gateBreakWasActive && gateBrokenUntil > wallNow;
        gateBrokenUntil = event.brokenUntil;
        gateBreakerSlot = event.slot;
        gateBreakWasActive = true;
        writeStoredGateBreak(gateBrokenUntil, gateBreakerSlot);
        syncGateTimerUi(wallNow);
        if (!wasAlreadyBroken) {
          const spec = getCarSlot(event.slot);
          const secs = Math.max(1, Math.ceil((event.brokenUntil - wallNow) / 1000));
          spawnSmashDebris();
          spawnConfetti(spec.color);
          shake = calm ? 0 : 18;
          beep(140, 0.16, 0.045);
          scheduleChime(() => beep(82, 0.22, 0.045), 60);
          say(`${spec.name} car smashed the gate! ${secs}s to drive through!`);
        }
      },
    });

    const reset = () => {
      clearTimers();
      const spec = getCarSlot(mySlot);
      car = {
        x: spec.spawnX,
        y: spec.spawnY,
        a: spec.spawnAngle,
        vx: 0,
        vy: 0,
      };
      path = [];
      gate = "closed";
      arm = 0;
      done = false;
      bay = null;
      hasMoved = false;
      isAuthAutoDriving = false;
      conf = [];
      smashParticles = [];
      boostFlames = [];
      respawnBoosters();
      cones = [
        [420, 590],
        [465, 630],
        [735, 630],
        [780, 590],
      ].map(([x, y]) => ({ x, y, vx: 0, vy: 0 }));
      E.value = "";
      P.value = "";
      sk?.clearRect(0, 0, skid.width, skid.height);
      syncGateTimerUi(Date.now());
      if (gateBrokenUntil > Date.now()) {
        const secs = Math.max(1, Math.ceil((gateBrokenUntil - Date.now()) / 1000));
        say(`Gate is broken! ${secs}s left — drive through to sign in!`);
      } else if (showManualBaysRef.current) {
        say("Drive into a bay to type, or just click a field");
      } else {
        say("Collect 5 orbs, press Shift, smash the gate");
      }
      sendPoseNow(false, false, false);
    };

    hatchFeedbackRef.current = (open: boolean) => {
      if (!mounted) return;
      if (open) {
        beep(210, 0.08, 0.035);
        scheduleChime(() => beep(320, 0.1, 0.035), 70);
        if (gate === "closed" && !done) {
          say("Drive into a bay to type, or just click a field");
        }
      } else {
        bay = null;
        beep(250, 0.08, 0.035);
        scheduleChime(() => beep(140, 0.1, 0.035), 70);
        if (gate === "closed" && !done) {
          say("Collect 5 orbs, press Shift, smash the gate");
        }
      }
    };

    const triggerBoost = () => {
      if (done || gate !== "closed") return;
      if (gateBrokenUntil > Date.now()) {
        sayTemp("Gate is already broken! Drive right through!", 2000);
        return;
      }
      if (!boostReady || boostFuel <= 0) {
        sayTemp(
          `Collect ${BOOSTER_COUNT} boosters (${boostersCollected}/${BOOSTER_COUNT}) to unlock Boost`,
          2200,
        );
        return;
      }
      if (boosting) return;
      (document.activeElement as HTMLElement | null)?.blur?.();
      hasMoved = true;
      isAuthAutoDriving = false;
      path = [];
      boosting = true;
      syncBoostUi();
      say("BOOSTING! Smash straight into the gate!");
      beep(440, 0.09, 0.045);
      scheduleChime(() => beep(720, 0.14, 0.045), 60);
      sendPoseNow(false, false, true);
    };
    triggerBoostRef.current = triggerBoost;

    const handleKeyDown = (e: KeyboardEvent) => {
      const t = document.activeElement as HTMLElement | null;
      if (t?.tagName === "INPUT") {
        if (e.key === "Escape") t.blur();
        return;
      }
      if (t?.tagName === "BUTTON" && (e.key === "Enter" || e.key === " ")) {
        return;
      }
      keys[e.code] = 1;
      if (/Arrow|Space/.test(e.code)) {
        e.preventDefault();
        hasMoved = true;
      }
      if (e.code === "ShiftLeft" || e.code === "ShiftRight") {
        triggerBoost();
      }
      if (e.code === "KeyH") {
        ownHornRing = 1;
        beep(310, 0.35);
        beep(390, 0.35);
        if (!lotFull) lobby?.publishHorn(mySlot);
      }
      if (e.code === "KeyR" && done) reset();
    };

    const handleKeyUp = (e: KeyboardEvent) => {
      delete keys[e.code];
    };

    const handleBlur = () => {
      keys = {};
    };

    const handlePointerDown = (e: PointerEvent) => {
      e.preventDefault();
      (document.activeElement as HTMLElement | null)?.blur?.();
      if (done) {
        reset();
        return;
      }
      hasMoved = true;
      isAuthAutoDriving = false;
      const r = cv.getBoundingClientRect();
      const x = (e.clientX - r.left - offsetX) / scale;
      const y = (e.clientY - r.top - offsetY) / scale;
      if (gateBrokenUntil > Date.now() && y < 320 && x >= 520 && x <= 680) {
        path = [[600, Math.min(312, Math.max(245, y))]];
      } else {
        path = [[x, Math.max(y, 320)]];
        if (y < 320 && (x < 500 || x > 700)) path = [[x, y]];
      }
    };

    const focusListeners = BAYS.map((b) => {
      const listener = () => {
        if (!showManualBaysRef.current) return;
        keys = {};
        if (!done && bay !== b) {
          hasMoved = true;
          bay = b;
          path = [
            [car.x, 430],
            [b.x + 150, 430],
            [b.x + 150, b.y + 85],
          ];
        }
      };
      b.i.addEventListener("focus", listener);
      return () => b.i.removeEventListener("focus", listener);
    });

    const handleSubmit = (e: SubmitEvent) => {
      e.preventDefault();
      if (document.activeElement === E) {
        P.focus();
        return;
      }
      (document.activeElement as HTMLElement | null)?.blur?.();
      if (!done) {
        hasMoved = true;
        isAuthAutoDriving = true;
        bay = null;
        path = [
          [600, 420],
          [600, 318],
        ];
      }
    };

    window.addEventListener("keydown", handleKeyDown);
    window.addEventListener("keyup", handleKeyUp);
    window.addEventListener("blur", handleBlur);
    cv.addEventListener("pointerdown", handlePointerDown);
    form.addEventListener("submit", handleSubmit);

    const fail = (t: string) => {
      gate = "closed";
      say(t);
      shake = calm ? 0 : 16;
      path = [];
      car.y = 335;
      car.vx = 0;
      car.vy = 280;
      beep(120, 0.3);
      sendPoseNow(false, false);
    };

    const completeGateEntry = (
      email: string,
      password: string,
      welcomeMsg: string,
      failMsg: string,
    ) => {
      gate = "checking";
      path = [];
      boosting = false;
      syncBoostUi();
      say("Checking your pass…");
      signInRef.current(email, password).then(
        (ok) => {
          if (!mounted) return;
          if (!ok) {
            fail(failMsg);
            return;
          }
          const mySpec = getCarSlot(mySlot);
          gate = "open";
          say(welcomeMsg);
          path = [
            [600, 320],
            [600, -90],
          ];
          beep(660);
          scheduleChime(() => beep(990, 0.25), 150);
          spawnConfetti(mySlot === 0 ? undefined : mySpec.color);
          // Notify other cars to celebrate WITHOUT sharing email or password
          if (!lotFull) lobby?.publishCelebrate(mySlot);
          sendPoseNow(false, true, false);
        },
        () => {
          if (!mounted) return;
          fail("Could not reach the server");
        },
      );
    };

    const check = () => {
      if (!E.value && !P.value && !isAuthAutoDriving && gateBrokenUntil <= Date.now()) {
        fail("Collect 5 orbs & press Shift to break the gate");
        return;
      }
      if (!E.value || !E.checkValidity() || P.value.length < 6) {
        fail("Enter a valid email and a password of 6+ characters");
        return;
      }
      completeGateEntry(
        E.value,
        P.value,
        "Gate open. Welcome, admin!",
        "Wrong email or password",
      );
    };

    const enterViaShortcut = () => {
      const creds = getShortcutCredentials();
      if (!creds) {
        fail("Shortcut credentials not configured — enter email & password");
        return;
      }
      completeGateEntry(
        creds.email,
        creds.password,
        "Entered broken gate. Welcome, admin!",
        "Shortcut sign-in failed — check admin credentials",
      );
    };

    const smashGate = () => {
      const wallNow = Date.now();
      gateBrokenUntil = wallNow + GATE_BROKEN_DURATION_MS;
      gateBreakerSlot = mySlot;
      gateBreakWasActive = true;
      writeStoredGateBreak(gateBrokenUntil, gateBreakerSlot);
      gateSmashGraceUntil = performance.now() + 700;
      boosting = false;
      boostReady = false;
      boostFuel = 0;
      boostersCollected = 0;
      syncBoostUi();
      syncGateTimerUi(wallNow);
      car.y = 336;
      car.vx = 0;
      car.vy = 165;
      path = [];
      shake = calm ? 0 : 22;
      spawnSmashDebris();
      spawnConfetti(getCarSlot(mySlot).color);
      beep(140, 0.16, 0.06);
      scheduleChime(() => beep(82, 0.24, 0.06), 60);
      scheduleChime(() => beep(660, 0.16, 0.04), 190);
      say("GATE SMASHED! 60s left — drive through to sign in!");
      if (!lotFull) {
        lobby?.publishGateBreak?.(mySlot, gateBrokenUntil);
      }
      sendPoseNow(false, false, false);
    };

    const update = (dt: number) => {
      const now = performance.now();
      const wallNow = Date.now();
      let gateBrokenNow = gateBrokenUntil > wallNow;

      if (gateBreakWasActive && !gateBrokenNow) {
        gateBreakWasActive = false;
        gateBrokenUntil = 0;
        gateBreakerSlot = null;
        gateSmashGraceUntil = 0;
        clearStoredGateBreak();
        respawnBoosters();
        if (gate === "closed" && !done) {
          beep(160, 0.14, 0.04);
          say("Gate re-locked! Collect 5 boosters to break it again");
        }
      }
      syncGateTimerUi(wallNow);

      if (tempMsgUntil > 0 && now >= tempMsgUntil) {
        tempMsgUntil = 0;
        msg.textContent = lastOwnMsg;
      }

      const K = (a: string, b: string) => (keys[a] || keys[b] ? 1 : 0);
      const up = K("ArrowUp", "KeyW");
      const dn = K("ArrowDown", "KeyS");
      const turn = K("ArrowRight", "KeyD") - K("ArrowLeft", "KeyA");

      if ((up || dn || turn) && gate === "closed") {
        path = [];
        isAuthAutoDriving = false;
      }

      let driftingNow = false;

      if (path.length) {
        const [tx, ty] = path[0];
        const dx = tx - car.x;
        const dy = ty - car.y;
        const d = Math.hypot(dx, dy);
        car.vx = 0;
        car.vy = 0;
        if (d < 6) {
          path.shift();
        } else {
          const da = Math.atan2(
            Math.sin(Math.atan2(dy, dx) - car.a),
            Math.cos(Math.atan2(dy, dx) - car.a),
          );
          car.a += da * Math.min(1, dt * 12);
          const s = Math.min(d, Math.min(480, 90 + d * 3) * dt);
          car.x += (dx / d) * s;
          car.y += (dy / d) * s;
        }
      } else if (gate !== "checking" && !done) {
        const c = Math.cos(car.a);
        const s = Math.sin(car.a);
        let f = car.vx * c + car.vy * s;
        let l = -car.vx * s + car.vy * c;
        if (boosting && boostFuel > 0) {
          const boostDrive = dn ? 0.35 : 1;
          f = Math.min(940, (f + boostDrive * 1320 * dt) * Math.pow(0.976, dt * 60));
          l *= Math.pow(keys.Space ? 0.94 : 0.82, dt * 60);
          car.a +=
            turn *
            (keys.Space ? 4.4 : 3.2) *
            dt *
            Math.max(-1, Math.min(1, f / 160));
          boostFuel = Math.max(0, boostFuel - dt / BOOST_DURATION_SEC);
          if (!calm) {
            shake = Math.max(shake, 2.2);
          }
          spawnBoostFlame(car.x, car.y, car.a);
        } else {
          f = (f + (up * 620 - dn * 420) * dt) * Math.pow(0.98, dt * 60);
          l *= Math.pow(keys.Space ? 0.96 : 0.8, dt * 60);
          car.a +=
            turn *
            (keys.Space ? 4.2 : 3) *
            dt *
            Math.max(-1, Math.min(1, f / 140));
        }
        car.vx = f * c - l * s;
        car.vy = f * s + l * c;
        car.x += car.vx * dt;
        car.y += car.vy * dt;

        driftingNow = Math.abs(l) > 35 || Boolean(keys.Space && Math.abs(f) > 90);
        if (sk && driftingNow) {
          sk.fillStyle = "rgba(0,0,0,.3)";
          for (const o of [-18, 18]) {
            sk.fillRect(
              car.x - c * 26 - s * o - 3 + SKID_PAD_X,
              car.y - s * 26 + c * o - 3 + SKID_PAD_Y,
              6,
              6,
            );
          }
        }

        // Boosting into a locked gate smashes it open for 60s for the entire lobby!
        if (
          !gateBrokenNow &&
          gate === "closed" &&
          boosting &&
          Math.abs(car.x - 600) < 74 &&
          car.y < 332 &&
          car.y > 220 &&
          Math.sin(car.a) < -0.35
        ) {
          smashGate();
          gateBrokenNow = true;
        }

        // If boost fuel runs out without breaking the gate, respawn all 5 boosters!
        if (boosting && boostFuel <= 0) {
          respawnBoosters();
          beep(240, 0.12, 0.045);
          scheduleChime(() => beep(140, 0.2, 0.045), 110);
          say("Boost wasted! Boosters respawned — collect 5 again");
        }

        // Static gate walls (unoccupied parked cars use exact OBB collision below)
        const walls: Array<[number, number, number, number]> = [
          [520, 0, 20, 280],
          [660, 0, 20, 280],
        ];
        if (gate !== "open" && !gateBrokenNow) walls.push([540, 262, 120, 16]);

        for (const [x, y, w, h] of walls) {
          const nx = car.x - Math.max(x, Math.min(car.x, x + w));
          const ny = car.y - Math.max(y, Math.min(car.y, y + h));
          const d = Math.hypot(nx, ny);
          if (d > 0 && d < 32) {
            const ux = nx / d;
            const uy = ny / d;
            const v = car.vx * ux + car.vy * uy;
            car.x += ux * (32 - d);
            car.y += uy * (32 - d);
            if (v < 0) {
              car.vx -= 1.5 * v * ux;
              car.vy -= 1.5 * v * uy;
              if (v < -170) {
                shake = calm ? 0 : 7;
                beep(90);
              }
            }
          }
        }

        // Exact full-body rotated OBB collision against live remote cars only
        const resolveCarHit = (
          tx: number,
          ty: number,
          ta: number,
          tvx: number,
          tvy: number,
          remoteId: string,
        ) => {
          const mtv = getCarMTV(car.x, car.y, car.a, tx, ty, ta);
          if (!mtv) return;

          car.x += mtv.ux * mtv.overlap;
          car.y += mtv.uy * mtv.overlap;

          const rvx = car.vx - tvx;
          const rvy = car.vy - tvy;
          const vn = rvx * mtv.ux + rvy * mtv.uy;
          if (vn < 0) {
            const bounce = 1.35 * vn;
            car.vx -= bounce * mtv.ux;
            car.vy -= bounce * mtv.uy;
            if (vn < -55) {
              const now = performance.now();
              if (now - lastBumpFeedbackAt > 350) {
                lastBumpFeedbackAt = now;
                shake = calm ? 0 : Math.min(10, 4 + Math.abs(vn) / 60);
                beep(115, 0.09, 0.04);
              }
              if (!lotFull) {
                lobby?.publishBump?.(
                  mySlot,
                  remoteId,
                  bounce * mtv.ux * 0.85,
                  bounce * mtv.uy * 0.85,
                );
              }
            }
          }
        };

        if (gate === "closed" && !isAuthAutoDriving) {
          for (const r of remoteCars.values()) {
            if (r.exiting) continue;
            resolveCarHit(r.x, r.y, r.a, r.vx, r.vy, r.id);
          }
        }

        const minX = -offsetX / scale + 30;
        const maxX = (vw - offsetX) / scale - 30;
        const minY = -offsetY / scale + 30;
        const maxY = (vh - offsetY) / scale - 30;
        car.x = Math.max(minX, Math.min(maxX, car.x));
        car.y = Math.max(minY, Math.min(maxY, car.y));

        if (showManualBaysRef.current) {
          const b = BAYS.find(
            (item) =>
              car.x > item.x &&
              car.x < item.x + 300 &&
              car.y > item.y &&
              car.y < item.y + 170,
          );
          if (!b) {
            bay = null;
          } else if (
            b !== bay &&
            Math.hypot(car.vx, car.vy) < 50 &&
            !up &&
            !dn &&
            !turn
          ) {
            bay = b;
            b.i.focus();
            say("Parked. Type, then press Enter or Esc to drive");
          }
        } else {
          bay = null;
        }
      }

      if (
        gate === "closed" &&
        Math.abs(car.x - 600) < 55 &&
        car.y < 325 &&
        car.y > 200 &&
        Math.sin(car.a) < (gateBrokenNow ? -0.5 : -0.7)
      ) {
        if (gateBrokenNow) {
          if (now >= gateSmashGraceUntil) {
            if (E.value.trim() && P.value) {
              check();
            } else {
              enterViaShortcut();
            }
          }
        } else {
          check();
        }
      }

      const barrierShouldOpen = gate === "open" || now < remoteGateOpenUntil;
      if (barrierShouldOpen) {
        arm = Math.min(1, arm + dt * 2.5);
      } else {
        arm = Math.max(0, arm - dt * 2.2);
      }

      if (gate === "open" && !done && car.y < -60) {
        done = true;
        say("Signed in ✓  Click anywhere to replay");
        redirectTimer = window.setTimeout(() => {
          if (mounted) onSuccessRef.current();
        }, 1000);
      }

      // Smoothly interpolate remote cars
      for (const r of remoteCars.values()) {
        const lerp = Math.min(1, dt * 14);
        r.x += (r.tx - r.x) * lerp;
        r.y += (r.ty - r.y) * lerp;
        const da = Math.atan2(Math.sin(r.ta - r.a), Math.cos(r.ta - r.a));
        r.a += da * lerp;
        if (sk && r.drifting) {
          const rc = Math.cos(r.a);
          const rs = Math.sin(r.a);
          sk.fillStyle = "rgba(0,0,0,.22)";
          for (const o of [-18, 18]) {
            sk.fillRect(
              r.x - rc * 26 - rs * o - 3 + SKID_PAD_X,
              r.y - rs * 26 + rc * o - 3 + SKID_PAD_Y,
              6,
              6,
            );
          }
        }
        if (r.hornRing > 0) r.hornRing = Math.max(0, r.hornRing - dt * 1.8);
        if (r.boosting) spawnBoostFlame(r.x, r.y, r.a);
      }
      if (ownHornRing > 0) ownHornRing = Math.max(0, ownHornRing - dt * 1.8);

      // Broadcast own car position throttled to ~20 Hz while moving (plus stop edge)
      const isMoving =
        path.length > 0 ||
        Math.hypot(car.vx, car.vy) > 4 ||
        Boolean(up || dn || turn) ||
        boosting ||
        gate === "open";
      if ((isMoving || lastSentMoving) && now - lastPoseSentAt >= POSE_INTERVAL_MS) {
        lastPoseSentAt = now;
        lastSentMoving = isMoving;
        sendPoseNow(driftingNow, gate === "open", boosting);
      }

      if (!gateBrokenNow && gate !== "open" && !done && !boostReady && !boosting) {
        for (const o of boosters) {
          if (!o.got && Math.hypot(car.x - o.x, car.y - o.y) < 42) {
            o.got = 1;
            boostersCollected = Math.min(BOOSTER_COUNT, boostersCollected + 1);
            if (boostersCollected >= BOOSTER_COUNT) {
              boostReady = true;
              boostFuel = 1;
              syncBoostUi();
              beep(660, 0.1, 0.05);
              scheduleChime(() => beep(880, 0.12, 0.05), 80);
              scheduleChime(() => beep(1175, 0.18, 0.05), 160);
              say("BOOST READY! Press Shift or click Boost to smash the gate!");
            } else {
              syncBoostUi();
              beep(520 + boostersCollected * 90, 0.09, 0.045);
              sayTemp(
                `Booster ${boostersCollected}/${BOOSTER_COUNT} collected — grab ${BOOSTER_COUNT}!`,
                1800,
              );
            }
          }
        }
      }

      for (let i = boostFlames.length - 1; i >= 0; i--) {
        const p = boostFlames[i];
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.life -= dt;
        if (p.life <= 0) boostFlames.splice(i, 1);
      }

      for (let i = smashParticles.length - 1; i >= 0; i--) {
        const p = smashParticles[i];
        p.vy += 680 * dt;
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.rot += p.vr * dt;
        p.life -= dt;
        if (p.life <= 0) smashParticles.splice(i, 1);
      }

      for (const o of cones) {
        const dx = o.x - car.x;
        const dy = o.y - car.y;
        const d = Math.hypot(dx, dy) || 1;
        if (d < 44) {
          o.vx = (dx / d) * 260;
          o.vy = (dy / d) * 260;
        }
        o.x += o.vx * dt;
        o.y += o.vy * dt;
        o.vx *= 0.93;
        o.vy *= 0.93;
        const coneMinX = -offsetX / scale + 15;
        const coneMaxX = (vw - offsetX) / scale - 15;
        const coneMinY = -offsetY / scale + 15;
        const coneMaxY = (vh - offsetY) / scale - 15;
        if (o.x < coneMinX || o.x > coneMaxX) o.vx *= -1;
        if (o.y < coneMinY || o.y > coneMaxY) o.vy *= -1;
      }

      for (const q of conf) {
        q.vy += 700 * dt;
        q.x += q.vx * dt;
        q.y += q.vy * dt;
      }
    };

    const draw = (t: number) => {
      if (!g) return;
      const box = (x: number, y: number, w: number, h: number, f: string, r = 0) => {
        g.fillStyle = f;
        g.beginPath();
        g.roundRect(x, y, w, h, r);
        g.fill();
      };
      const disc = (x: number, y: number, r: number, f: string) => {
        g.fillStyle = f;
        g.beginPath();
        g.arc(x, y, r, 0, 7);
        g.fill();
      };
      const text = (label: string, x: number, y: number, size: number, f: string) => {
        g.fillStyle = f;
        g.font = `700 ${size}px "Plus Jakarta Sans",system-ui,sans-serif`;
        g.textAlign = "center";
        g.fillText(label, x, y);
      };
      const drawBeam = (x: number, y: number, a: number, alpha = 0.35) => {
        g.save();
        g.translate(x, y);
        g.rotate(a);
        const beam = g.createLinearGradient(40, 0, 230, 0);
        beam.addColorStop(0, `rgba(255,240,170,${alpha})`);
        beam.addColorStop(1, "rgba(255,240,170,0)");
        g.fillStyle = beam;
        g.beginPath();
        g.moveTo(40, -14);
        g.lineTo(230, -70);
        g.lineTo(230, 70);
        g.lineTo(40, 14);
        g.fill();
        g.restore();
      };
      const drawCar = (x: number, y: number, a: number, col: string) => {
        g.save();
        g.translate(x, y);
        g.rotate(a);
        box(-38, -19, 84, 48, "rgba(0,0,0,.3)", 15);
        for (const wx of [-30, 14]) {
          for (const wy of [-27, 19]) {
            box(wx, wy, 18, 8, "#05081A", 3);
          }
        }
        box(-42, -23, 84, 46, col, 15);
        box(2, -18, 18, 36, "#1C2A5E", 6);
        box(-30, -17, 12, 34, "#1C2A5E", 4);
        box(-16, -18, 18, 36, "rgba(255,255,255,.2)", 4);
        for (const ly of [-18, 9]) {
          box(36, ly, 6, 9, "#FFF6C2", 2);
          box(-42, ly, 5, 9, "#FF4D4F", 2);
        }
        g.restore();
      };
      const drawHornRing = (x: number, y: number, ring: number, col: string) => {
        if (ring <= 0) return;
        g.save();
        g.strokeStyle = col;
        g.globalAlpha = ring * 0.85;
        g.lineWidth = 4;
        g.beginPath();
        g.arc(x, y, 42 + (1 - ring) * 58, 0, Math.PI * 2);
        g.stroke();
        g.restore();
      };
      const drawCarLabel = (x: number, y: number, label: string, color: string) => {
        const width = Math.max(54, label.length * 8 + 18);
        box(x - width / 2, y - 62, width, 20, "rgba(14,26,69,.86)", 10);
        g.strokeStyle = color;
        g.lineWidth = 1.6;
        g.beginPath();
        g.roundRect(x - width / 2, y - 62, width, 20, 10);
        g.stroke();
        text(label, x, y - 47.5, 11.5, color);
      };

      const drawBolt = (x: number, y: number, s: number, fill: string) => {
        g.fillStyle = fill;
        g.beginPath();
        g.moveTo(x + 2 * s, y - 10 * s);
        g.lineTo(x - 7 * s, y + 1 * s);
        g.lineTo(x - 1 * s, y + 1 * s);
        g.lineTo(x - 3 * s, y + 10 * s);
        g.lineTo(x + 7 * s, y - 1 * s);
        g.lineTo(x + 1 * s, y - 1 * s);
        g.closePath();
        g.fill();
      };
      const drawBrokenWallCracks = (wx: number, wy: number, side: "left" | "right") => {
        const impactX = side === "left" ? wx + 20 : wx;
        g.save();
        g.fillStyle = "rgba(10,16,30,.48)";
        g.beginPath();
        g.arc(impactX, 266, 26, 0, Math.PI * 2);
        g.fill();
        g.fillStyle = "#14253A";
        const dir = side === "left" ? -1 : 1;
        g.beginPath();
        g.moveTo(impactX, wy + 250);
        g.lineTo(impactX + dir * 10, wy + 258);
        g.lineTo(impactX + dir * 4, wy + 266);
        g.lineTo(impactX + dir * 12, wy + 272);
        g.lineTo(impactX, wy + 279);
        g.closePath();
        g.fill();
        g.beginPath();
        g.moveTo(impactX, wy + 188);
        g.lineTo(impactX + dir * 7, wy + 195);
        g.lineTo(impactX, wy + 204);
        g.closePath();
        g.fill();
        g.strokeStyle = "#1C1408";
        g.lineWidth = 2.2;
        g.beginPath();
        g.moveTo(impactX, wy + 258);
        g.lineTo(impactX + dir * 14, wy + 244);
        g.lineTo(impactX + dir * 9, wy + 230);
        g.lineTo(impactX + dir * 18, wy + 216);
        g.moveTo(impactX, wy + 266);
        g.lineTo(impactX + dir * 16, wy + 271);
        g.moveTo(impactX + dir * 6, wy + 195);
        g.lineTo(impactX + dir * 17, wy + 182);
        g.stroke();
        g.restore();
      };
      const drawBrokenBarrier = () => {
        // Left snapped stub hanging down from hinge (542, 270)
        g.save();
        g.translate(542, 270);
        g.rotate(0.48);
        g.fillStyle = "#FFFFFF";
        g.beginPath();
        g.moveTo(0, -8);
        g.lineTo(40, -8);
        g.lineTo(34, -2);
        g.lineTo(44, 3);
        g.lineTo(31, 8);
        g.lineTo(0, 8);
        g.closePath();
        g.fill();
        box(14, -8, 16, 16, "#FF4D4F");
        g.strokeStyle = "#14253A";
        g.lineWidth = 1.5;
        g.beginPath();
        g.moveTo(40, -8);
        g.lineTo(34, -2);
        g.lineTo(44, 3);
        g.lineTo(31, 8);
        g.stroke();
        g.restore();

        // Right snapped stub bent downward/outward from hinge (658, 270)
        g.save();
        g.translate(658, 270);
        g.rotate(Math.PI - 0.56);
        g.fillStyle = "#FFFFFF";
        g.beginPath();
        g.moveTo(0, -8);
        g.lineTo(42, -8);
        g.lineTo(34, -1);
        g.lineTo(46, 4);
        g.lineTo(36, 8);
        g.lineTo(0, 8);
        g.closePath();
        g.fill();
        box(12, -8, 16, 16, "#FF4D4F");
        g.strokeStyle = "#14253A";
        g.lineWidth = 1.5;
        g.beginPath();
        g.moveTo(42, -8);
        g.lineTo(34, -1);
        g.lineTo(46, 4);
        g.lineTo(36, 8);
        g.stroke();
        g.restore();

        // Scattered broken barrier chunks & yellow concrete chips on the asphalt
        const debris: ReadonlyArray<[number, number, number, number, number, string]> = [
          [576, 252, 20, 9, 0.35, "#FF4D4F"],
          [608, 240, 22, 8, -0.45, "#FFFFFF"],
          [595, 294, 16, 8, 0.8, "#FFFFFF"],
          [626, 290, 14, 7, -0.2, "#FF4D4F"],
          [556, 296, 8, 6, 0.5, "#E8B83E"],
          [644, 248, 7, 5, -0.6, "#E8B83E"],
          [564, 232, 6, 5, 1.1, "#E8B83E"],
          [632, 260, 7, 5, 0.2, "#E8B83E"],
        ];
        for (const [dx, dy, dw, dh, rot, col] of debris) {
          g.save();
          g.translate(dx, dy);
          g.rotate(rot);
          box(-dw / 2, -dh / 2, dw, dh, col, 2);
          g.restore();
        }
      };

      const gateBrokenNow = gateBrokenUntil > Date.now();
      g.save();
      g.fillStyle = "#14253A";
      g.fillRect(0, 0, vw, vh);
      g.translate(offsetX, offsetY);
      g.scale(scale, scale);

      if (shake > 0.5) {
        g.translate((Math.random() - 0.5) * shake, (Math.random() - 0.5) * shake);
        shake *= 0.88;
      }

      const viewLeft = -offsetX / scale;
      const viewRight = (vw - offsetX) / scale;
      const viewTop = -offsetY / scale;

      const startDash = Math.floor(viewLeft / 80) * 80 + 20;
      for (let x = startDash; x < viewRight + 80; x += 80) {
        box(x, 456, 40, 5, "rgba(255,255,255,.12)");
      }
      g.drawImage(skid, -SKID_PAD_X, -SKID_PAD_Y);

      // Headlight beams for all active cars
      for (const r of remoteCars.values()) {
        drawBeam(r.x, r.y, r.a, 0.2);
      }
      drawBeam(car.x, car.y, car.a, 0.35);

      if (showManualBaysRef.current) {
        for (const b of BAYS) {
          const ok = b.i === E ? Boolean(E.value && E.checkValidity()) : P.value.length >= 6;
          if (ok || bay === b) {
            box(
              b.x,
              b.y,
              300,
              170,
              ok ? "rgba(47,224,122,.2)" : "rgba(245,184,0,.18)",
              8,
            );
          }
          g.strokeStyle = ok ? "#5BC99B" : "#fff";
          g.lineWidth = 5;
          g.setLineDash([18, 10]);
          g.strokeRect(b.x, b.y, 300, 170);
          g.setLineDash([]);
          text(b.n + (ok ? " ✓" : ""), b.x + 150, b.y + 35, 26, "rgba(255,255,255,.75)");
        }
      }

      for (const x of [520, 660]) box(x, 0, 20, 280, "#E8B83E", 6);
      if (gateBrokenNow) {
        drawBrokenWallCracks(520, 0, "left");
        drawBrokenWallCracks(660, 0, "right");
      }
      text("DASHBOARD", 600, 70, 17, "#fff");
      text("▲", 600, 45, 26, "#5BC99B");

      if (gateBrokenNow) {
        drawBrokenBarrier();
        const pulse = 0.72 + Math.sin(t / 180) * 0.28;
        g.save();
        g.globalAlpha = pulse;
        text("DRIVE IN ▲", 600, 185, 14, "#5BC99B");
        g.restore();
      } else {
        g.save();
        g.translate(542, 270);
        g.rotate((-arm * Math.PI) / 2);
        box(0, -8, 118, 16, "#fff", 8);
        for (let x = 20; x < 110; x += 36) box(x, -8, 18, 16, "#FF4D4F");
        g.restore();
      }

      const blink = Math.sin(t / 140) > 0;
      disc(530, 270, 19, "#14253A");
      disc(
        530,
        270,
        10,
        gateBrokenNow
          ? blink
            ? "#5BC99B"
            : "#FFD66B"
          : showManualBaysRef.current && E.value && E.checkValidity()
            ? "#5BC99B"
            : "#C8554D",
      );
      disc(670, 270, 19, "#14253A");
      disc(
        670,
        270,
        10,
        gateBrokenNow
          ? blink
            ? "#5BC99B"
            : "#FFD66B"
          : showManualBaysRef.current && P.value.length >= 6
            ? "#5BC99B"
            : "#C8554D",
      );

      if (!gateBrokenNow) {
        for (const o of boosters) {
          if (!o.got) {
            const w = 1 + Math.sin(t / 230 + o.x * 0.03) * 0.12;
            g.save();
            g.globalAlpha = 0.28 + Math.sin(t / 210 + o.y * 0.02) * 0.12;
            disc(o.x, o.y, 25 * w, "#00D4FF");
            g.restore();
            disc(o.x, o.y, 18.5 * w, "#FF7A29");
            disc(o.x, o.y, 15 * w, "#FFFFFF");
            if (logoImg.complete && logoImg.naturalWidth > 0) {
              const s = 22 * w;
              g.drawImage(logoImg, o.x - s / 2, o.y - s / 2, s, s);
            } else {
              drawBolt(o.x, o.y, 0.9 * w, "#14253A");
            }
          }
        }
      }

      for (const p of boostFlames) {
        g.save();
        g.globalAlpha = Math.max(0, p.life / p.maxLife);
        disc(p.x, p.y, p.r * (0.4 + 0.6 * (p.life / p.maxLife)), p.c);
        g.restore();
      }

      for (const o of cones) {
        disc(o.x, o.y, 15, "#FF7A29");
        disc(o.x, o.y, 9, "#fff");
        disc(o.x, o.y, 4, "#FF7A29");
      }

      // Draw live remote players' cars only (no placeholder parked cars)
      for (const r of remoteCars.values()) {
        const spec = getCarSlot(r.slot);
        drawHornRing(r.x, r.y, r.hornRing, spec.color);
        drawCar(r.x, r.y, r.a, spec.color);
        drawCarLabel(r.x, r.y, spec.name.toUpperCase(), spec.color);
      }

      // Draw your own car on top
      const mySpec = getCarSlot(mySlot);
      if (boostReady && !boosting) {
        g.save();
        g.strokeStyle = "#00D4FF";
        g.globalAlpha = 0.45 + Math.sin(t / 150) * 0.3;
        g.lineWidth = 3.5;
        g.beginPath();
        g.arc(car.x, car.y, 48 + Math.sin(t / 150) * 4, 0, Math.PI * 2);
        g.stroke();
        g.restore();
      }
      drawHornRing(car.x, car.y, ownHornRing, mySpec.color);
      drawCar(car.x, car.y, car.a, mySpec.color);
      if (remoteCars.size > 0 || mySlot !== 0) {
        drawCarLabel(car.x, car.y, `YOU · ${mySpec.name.toUpperCase()}`, mySpec.color);
      }

      for (const p of smashParticles) {
        g.save();
        g.globalAlpha = Math.max(0, Math.min(1, p.life));
        g.translate(p.x, p.y);
        g.rotate(p.rot);
        box(-p.w / 2, -p.h / 2, p.w, p.h, p.c, 2);
        g.restore();
      }

      for (const q of conf) box(q.x, q.y, 8, 12, q.c, 2);

      // Top-left booster charge / fuel HUD pill
      const hudX = viewLeft + 18;
      const hudY = viewTop + 18;
      const hudW = 216;
      const hudH = 38;
      box(hudX, hudY, hudW, hudH, "rgba(14,26,69,.82)", 19);
      g.strokeStyle = boosting
        ? "#00D4FF"
        : boostReady
          ? "#FF9F1C"
          : "rgba(255,255,255,.16)";
      g.lineWidth = 1.6;
      g.beginPath();
      g.roundRect(hudX, hudY, hudW, hudH, 19);
      g.stroke();
      disc(hudX + 20, hudY + 19, 12.5, "#FFFFFF");
      if (logoImg.complete && logoImg.naturalWidth > 0) {
        g.drawImage(logoImg, hudX + 20 - 8.5, hudY + 19 - 8.5, 17, 17);
      } else {
        drawBolt(
          hudX + 20,
          hudY + 19,
          0.75,
          boosting ? "#00D4FF" : "#14253A",
        );
      }
      if (boosting) {
        box(hudX + 38, hudY + 13, 102, 12, "rgba(255,255,255,.15)", 6);
        box(
          hudX + 38,
          hudY + 13,
          Math.max(2, 102 * boostFuel),
          12,
          boostFuel > 0.3 ? "#00D4FF" : "#FF7A29",
          6,
        );
        text("BOOST", hudX + 178, hudY + 23.5, 12, "#00D4FF");
      } else {
        for (let i = 0; i < BOOSTER_COUNT; i++) {
          box(
            hudX + 38 + i * 20,
            hudY + 13,
            15,
            12,
            i < boostersCollected ? (boostReady ? "#00D4FF" : "#FF9F1C") : "rgba(255,255,255,.18)",
            4,
          );
        }
        text(
          boostReady ? "READY" : `${boostersCollected}/${BOOSTER_COUNT}`,
          hudX + 176,
          hudY + 23.5,
          12.5,
          boostReady ? "#00D4FF" : "#FFD66B",
        );
      }

      g.restore();
    };

    reset();
    let last = 0;
    const loop = (t = 0) => {
      if (!mounted) return;
      const dt = Math.min(0.033, (t - last) / 1000);
      last = t;
      update(dt);
      draw(t);
      rafId = window.requestAnimationFrame(loop);
    };
    rafId = window.requestAnimationFrame(loop);

    return () => {
      mounted = false;
      window.cancelAnimationFrame(rafId);
      clearTimers();
      lobby?.destroy();
      lobby = null;
      window.removeEventListener("resize", fit);
      window.removeEventListener("keydown", handleKeyDown);
      window.removeEventListener("keyup", handleKeyUp);
      window.removeEventListener("blur", handleBlur);
      cv.removeEventListener("pointerdown", handlePointerDown);
      form.removeEventListener("submit", handleSubmit);
      for (const removeFocus of focusListeners) removeFocus();
      if (ac) {
        void ac.close().catch(() => {});
        ac = null;
      }
    };
  }, []);

  return (
    <div
      style={{
        position: "fixed",
        inset: 0,
        margin: 0,
        height: "100%",
        width: "100%",
        overflow: "hidden",
        backgroundColor: "#18234F",
        fontFamily: "Hind, system-ui, sans-serif",
        color: "#fff",
      }}
    >
      <canvas
        ref={canvasRef}
        width={W}
        height={H}
        style={{
          position: "absolute",
          inset: 0,
          width: "100%",
          height: "100%",
          touchAction: "none",
        }}
      />

      <div
        ref={stageRef}
        data-stage="login-overlay"
        style={{
          position: "absolute",
          left: "50%",
          top: "50%",
          width: W,
          height: H,
          transformOrigin: "0 0",
          pointerEvents: "none",
        }}
      >
        <form ref={formRef} noValidate>
          <label
            style={{
              position: "absolute",
              top: 322,
              left: 120,
              width: 300,
              fontWeight: 700,
              pointerEvents: showManualBays ? "auto" : "none",
              opacity: showManualBays ? 1 : 0,
              visibility: showManualBays ? "visible" : "hidden",
              transform: showManualBays ? "translateY(0)" : "translateY(10px)",
              transition:
                "opacity 0.28s ease, transform 0.28s ease, visibility 0.28s",
            }}
          >
            Email
            <input
              ref={emailRef}
              type="email"
              name="email"
              autoComplete="username"
              required
              className="sthavya-drive-input sthavya-login-input"
              style={inputBaseStyle}
            />
          </label>

          <label
            style={{
              position: "absolute",
              top: 322,
              left: 780,
              width: 300,
              fontWeight: 700,
              pointerEvents: showManualBays ? "auto" : "none",
              opacity: showManualBays ? 1 : 0,
              visibility: showManualBays ? "visible" : "hidden",
              transform: showManualBays ? "translateY(0)" : "translateY(10px)",
              transition:
                "opacity 0.28s ease, transform 0.28s ease, visibility 0.28s",
            }}
          >
            Password
            <div style={{ position: "relative", marginTop: 4 }}>
              <input
                ref={passwordRef}
                type={showPassword ? "text" : "password"}
                name="password"
                autoComplete="current-password"
                className="sthavya-drive-input sthavya-login-input"
                style={{ ...inputBaseStyle, marginTop: 0, paddingRight: 44 }}
              />
              <button
                type="button"
                aria-label={showPassword ? "Hide password" : "Show password"}
                aria-pressed={showPassword}
                onMouseDown={(e) => e.preventDefault()}
                onClick={() => setShowPassword((v) => !v)}
                style={eyeButtonStyle}
              >
                {showPassword ? (
                  <EyeOff size={20} strokeWidth={2} />
                ) : (
                  <Eye size={20} strokeWidth={2} />
                )}
              </button>
            </div>
          </label>

          <button
            type="submit"
            style={{
              position: "absolute",
              left: 422,
              width: 170,
              height: 44,
              top: 696,
              padding: "0 11px 2px",
              border: "1px solid #FFE28A",
              borderBottom: "3.5px solid #9E6F09",
              borderRadius: 11,
              background:
                "linear-gradient(180deg, #FFD452 0%, #F0B41C 58%, #DA990C 100%)",
              color: "#0E1A45",
              fontFamily: signFont,
              fontWeight: 700,
              fontSize: 16,
              letterSpacing: "0.02em",
              display: "inline-flex",
              alignItems: "center",
              justifyContent: "space-between",
              gap: 6,
              cursor: "pointer",
              overflow: "hidden",
              boxShadow:
                "0 8px 20px rgba(0,0,0,.42), inset 0 1px 0 rgba(255,255,255,.55)",
              pointerEvents: showManualBays ? "auto" : "none",
              opacity: showManualBays ? 1 : 0,
              visibility: showManualBays ? "visible" : "hidden",
              transform: showManualBays ? "translateY(0)" : "translateY(8px)",
              transition:
                "opacity 0.25s ease, transform 0.25s ease, visibility 0.25s",
            }}
          >
            {/* Subtle diagonal sheen */}
            <span
              aria-hidden="true"
              style={{
                position: "absolute",
                inset: 0,
                backgroundImage:
                  "repeating-linear-gradient(-55deg, transparent 0px, transparent 10px, rgba(14,26,69,.055) 10px, rgba(14,26,69,.055) 14px)",
                pointerEvents: "none",
              }}
            />
            <span
              style={{
                position: "relative",
                display: "inline-flex",
                alignItems: "center",
                gap: 7,
              }}
            >
              {/* Parking-bay + miniature top-down car SVG */}
              <svg
                width="24"
                height="24"
                viewBox="0 0 24 24"
                aria-hidden="true"
                style={{ flexShrink: 0 }}
              >
                <rect
                  x="1.5"
                  y="1.5"
                  width="21"
                  height="21"
                  rx="5.5"
                  fill="#0E1A45"
                />
                <rect
                  x="4"
                  y="4"
                  width="16"
                  height="16"
                  rx="3.5"
                  fill="none"
                  stroke="#FFD452"
                  strokeWidth="1.2"
                  strokeDasharray="3 2"
                />
                {/* Tiny parked car silhouette */}
                <rect x="8.2" y="6.2" width="7.6" height="11.6" rx="2.6" fill="#FFD452" />
                <rect x="9.5" y="8.2" width="5" height="2.4" rx="0.8" fill="#0E1A45" />
                <rect x="9.5" y="13.5" width="5" height="2" rx="0.7" fill="#0E1A45" />
              </svg>
              <span>Auto-park</span>
            </span>
            <span
              style={{
                position: "relative",
                display: "inline-flex",
                alignItems: "center",
                justifyContent: "center",
                width: 24,
                height: 22,
                borderRadius: 5,
                border: "1px solid rgba(14,26,69,.32)",
                borderBottomWidth: 2,
                backgroundColor: "rgba(255,255,255,.36)",
                fontSize: 13,
                lineHeight: 1,
                flexShrink: 0,
              }}
            >
              {"⏎"}
            </span>
          </button>

          <button
            type="button"
            disabled={boostUi.phase !== "ready"}
            aria-label={
              boostUi.phase === "ready"
                ? "Boost (Shift)"
                : boostUi.phase === "active"
                  ? "Boosting"
                  : `Boost locked (${boostUi.collected}/${BOOSTER_COUNT})`
            }
            onMouseDown={(e) => e.preventDefault()}
            onClick={() => triggerBoostRef.current()}
            style={{
              position: "absolute",
              left: showManualBays ? 608 : 515,
              width: 170,
              height: 44,
              top: 696,
              padding:
                boostUi.phase === "locked" ? "0 12px 7px" : "0 11px 2px",
              border:
                boostUi.phase === "ready"
                  ? "1px solid #FFE28A"
                  : boostUi.phase === "active"
                    ? "1px solid #9AE6FF"
                    : "1px solid rgba(148,163,200,.28)",
              borderBottom:
                boostUi.phase === "ready"
                  ? "3.5px solid #9A2F08"
                  : boostUi.phase === "active"
                    ? "3.5px solid #0369A1"
                    : "3.5px solid #070D19",
              borderRadius: 11,
              background:
                boostUi.phase === "active"
                  ? "linear-gradient(180deg, #38E4FF 0%, #00B8EE 60%, #0284C7 100%)"
                  : boostUi.phase === "ready"
                    ? "linear-gradient(180deg, #FFA236 0%, #FF6B1A 55%, #DC4409 100%)"
                    : "linear-gradient(180deg, #17243D 0%, #0E172A 100%)",
              color: boostUi.phase === "locked" ? "#D5DCF0" : "#0B1426",
              fontFamily: signFont,
              fontWeight: 700,
              fontSize: 16,
              letterSpacing: "0.025em",
              display: "inline-flex",
              alignItems: "center",
              justifyContent:
                boostUi.phase === "ready" ? "space-between" : "center",
              gap: 7,
              cursor: boostUi.phase === "ready" ? "pointer" : "not-allowed",
              overflow: "hidden",
              boxShadow:
                boostUi.phase === "active"
                  ? "0 0 22px rgba(0,212,255,.55), 0 8px 20px rgba(0,0,0,.4)"
                  : boostUi.phase === "ready"
                    ? "0 0 18px rgba(255,122,41,.48), 0 8px 20px rgba(0,0,0,.42), inset 0 1px 0 rgba(255,255,255,.4)"
                    : "0 8px 20px rgba(0,0,0,.38), inset 0 1px 0 rgba(255,255,255,.06)",
              pointerEvents: "auto",
              transition:
                "left 0.25s ease, box-shadow 0.25s ease, background 0.25s ease",
            }}
          >
            {/* Dynamic speed chevron overlay when ready / active */}
            {boostUi.phase !== "locked" && (
              <span
                aria-hidden="true"
                style={{
                  position: "absolute",
                  inset: 0,
                  backgroundImage:
                    "repeating-linear-gradient(-55deg, transparent 0px, transparent 9px, rgba(255,255,255,.12) 9px, rgba(255,255,255,.12) 13px)",
                  pointerEvents: "none",
                }}
              />
            )}

            <span
              style={{
                position: "relative",
                display: "inline-flex",
                alignItems: "center",
                gap: 7,
              }}
            >
              {/* Custom NOS Nitro Bottle SVG with dynamic fill level */}
              <svg
                width="22"
                height="24"
                viewBox="0 0 22 24"
                aria-hidden="true"
                style={{ flexShrink: 0 }}
              >
                {/* Nozzle valve */}
                <rect
                  x="8.5"
                  y="1.5"
                  width="5"
                  height="2.5"
                  rx="1"
                  fill={boostUi.phase === "locked" ? "#64748B" : "#0B1426"}
                />
                <rect
                  x="9.5"
                  y="4"
                  width="3"
                  height="2.2"
                  fill={boostUi.phase === "locked" ? "#475569" : "#0B1426"}
                />
                {/* Bottle outline */}
                <rect
                  x="5.5"
                  y="6"
                  width="11"
                  height="14.5"
                  rx="4"
                  fill={
                    boostUi.phase === "active"
                      ? "#061529"
                      : boostUi.phase === "ready"
                        ? "#1E120A"
                        : "#080E1C"
                  }
                  stroke={
                    boostUi.phase === "active"
                      ? "#061529"
                      : boostUi.phase === "ready"
                        ? "#0B1426"
                        : "#4A5C80"
                  }
                  strokeWidth="1.4"
                />
                {/* Internal glowing nitro fuel fill */}
                {(() => {
                  const fillRatio =
                    boostUi.phase === "locked"
                      ? boostUi.collected / BOOSTER_COUNT
                      : 1;
                  const fillH = Math.round(11.5 * fillRatio);
                  if (fillH <= 0) return null;
                  return (
                    <rect
                      x="7.2"
                      y={19 - fillH}
                      width="7.6"
                      height={fillH}
                      rx="2"
                      fill={
                        boostUi.phase === "active"
                          ? "#00E5FF"
                          : boostUi.phase === "ready"
                            ? "#FFD452"
                            : "#FF9F1C"
                      }
                    />
                  );
                })()}
                {/* Mini lightning spark */}
                <path
                  d="M11.6 8.5 8.8 13.2h2.2l-.7 3.6 3-4.7h-2.2z"
                  fill={
                    boostUi.phase === "active"
                      ? "#FFFFFF"
                      : boostUi.phase === "ready"
                        ? "#0B1426"
                        : "#CBD4EE"
                  }
                />
                {/* Jet flame tip when ready or active */}
                {boostUi.phase !== "locked" && (
                  <path
                    d="M8.5 21.2 11 24l2.5-2.8z"
                    fill={boostUi.phase === "active" ? "#FFFFFF" : "#00E5FF"}
                  />
                )}
              </svg>

              <span>
                {boostUi.phase === "active"
                  ? "Boosting!"
                  : boostUi.phase === "ready"
                    ? "Boost"
                    : `Boost ${boostUi.collected}/${BOOSTER_COUNT}`}
              </span>
            </span>

            {boostUi.phase === "ready" && (
              <span
                style={{
                  position: "relative",
                  display: "inline-flex",
                  alignItems: "center",
                  justifyContent: "center",
                  padding: "2px 6px",
                  borderRadius: 5,
                  border: "1px solid rgba(11,20,38,.36)",
                  borderBottomWidth: 2,
                  backgroundColor: "rgba(255,255,255,.3)",
                  fontSize: 11,
                  lineHeight: 1.15,
                  flexShrink: 0,
                }}
              >
                (Shift)
              </span>
            )}

            {/* Embedded 5-cell nitro pressure bar when locked */}
            {boostUi.phase === "locked" && (
              <span
                aria-hidden="true"
                style={{
                  position: "absolute",
                  left: 10,
                  right: 10,
                  bottom: 4,
                  height: 3.5,
                  display: "grid",
                  gridTemplateColumns: `repeat(${BOOSTER_COUNT}, 1fr)`,
                  gap: 3,
                }}
              >
                {Array.from({ length: BOOSTER_COUNT }, (_, idx) => (
                  <span
                    key={idx}
                    style={{
                      borderRadius: 2,
                      backgroundColor:
                        idx < boostUi.collected
                          ? "#FF9F1C"
                          : "rgba(185,194,232,.16)",
                      boxShadow:
                        idx < boostUi.collected
                          ? "0 0 6px rgba(255,159,28,.65)"
                          : "none",
                      transition: "background-color 0.2s ease",
                    }}
                  />
                ))}
              </span>
            )}
          </button>
        </form>

        <div
          ref={msgRef}
          role="status"
          aria-live="polite"
          style={{
            position: "absolute",
            left: 300,
            width: 600,
            top: 405,
            textAlign: "center",
            fontSize: 19,
            fontWeight: 700,
            color: "#FFD66B",
            pointerEvents: "none",
          }}
        />
      </div>

      {/* Disguised asphalt utility hatch (top right) — toggles manual login bays */}
      <button
        type="button"
        aria-label="Toggle floor hatch"
        aria-expanded={showManualBays}
        onMouseDown={(e) => e.preventDefault()}
        onClick={() => {
          hasToggledHatchRef.current = true;
          setShowManualBays((prev) => {
            const next = !prev;
            if (!next) {
              const active = document.activeElement as HTMLElement | null;
              if (
                active &&
                (active === emailRef.current || active === passwordRef.current)
              ) {
                active.blur();
              }
            }
            return next;
          });
        }}
        style={{
          position: "fixed",
          right: 20,
          top: 18,
          width: 48,
          height: 48,
          padding: 0,
          margin: 0,
          border: 0,
          borderRadius: "50%",
          background: "transparent",
          cursor: "default",
          pointerEvents: "auto",
          outline: "none",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          zIndex: 4,
        }}
      >
        <svg
          width="48"
          height="48"
          viewBox="0 0 56 56"
          aria-hidden="true"
          style={{
            overflow: "visible",
            filter: showManualBays
              ? "drop-shadow(0 0 10px rgba(232,184,62,.35))"
              : "none",
            transition: "filter 0.3s ease",
          }}
        >
          {/* Recessed asphalt rim */}
          <circle cx="28" cy="28" r="26" fill="#0E1B2E" />
          <circle
            cx="28"
            cy="28"
            r="24.5"
            fill="none"
            stroke={showManualBays ? "#E8B83E" : "rgba(255,255,255,.06)"}
            strokeWidth={showManualBays ? 1.6 : 1}
            style={{ transition: "stroke 0.3s ease" }}
          />
          {/* Rotating cast-iron hatch cover */}
          <g
            style={{
              transform: showManualBays ? "rotate(45deg)" : "rotate(0deg)",
              transformOrigin: "28px 28px",
              transition: "transform 0.38s cubic-bezier(.22,1,.36,1)",
            }}
          >
            <circle cx="28" cy="28" r="22" fill="#1A2B45" />
            <circle
              cx="28"
              cy="28"
              r="22"
              fill="none"
              stroke="#0D1727"
              strokeWidth="1.5"
            />
            <circle
              cx="28"
              cy="28"
              r="17.5"
              fill="none"
              stroke="rgba(185,194,232,.11)"
              strokeWidth="1"
            />
            <circle
              cx="28"
              cy="28"
              r="12"
              fill="none"
              stroke="rgba(10,18,32,.75)"
              strokeWidth="1.2"
            />
            {/* Subtle utility hatch grip ribs */}
            <path
              d="M15 28h5M36 28h5M28 15v5M28 36v5"
              stroke="rgba(185,194,232,.16)"
              strokeWidth="1.5"
              strokeLinecap="round"
            />
            {/* Center keyway seam */}
            <rect
              x="23.5"
              y="26.5"
              width="9"
              height="3"
              rx="1.5"
              fill={showManualBays ? "#E8B83E" : "#0C1524"}
              style={{ transition: "fill 0.3s ease" }}
            />
            {/* 6 perimeter iron rivets */}
            {[0, 60, 120, 180, 240, 300].map((deg, idx) => {
              const rad = (deg * Math.PI) / 180;
              const cx = 28 + Math.cos(rad) * 19.6;
              const cy = 28 + Math.sin(rad) * 19.6;
              const lit = showManualBays && (idx === 0 || idx === 3);
              return (
                <circle
                  key={deg}
                  cx={cx}
                  cy={cy}
                  r={lit ? 1.8 : 1.3}
                  fill={lit ? "#5BC99B" : "#0F1B2E"}
                  style={{ transition: "fill 0.3s ease" }}
                />
              );
            })}
          </g>
        </svg>
      </button>

      {gateTimerUi && (() => {
        const secs = gateTimerUi.secondsLeft;
        const fraction = Math.max(0, Math.min(1, secs / (GATE_BROKEN_DURATION_MS / 1000)));
        const ringR = 39;
        const ringC = 2 * Math.PI * ringR;
        const isUrgent = secs <= 15;
        const accent = isUrgent ? "#FF5A5F" : secs <= 30 ? "#FF9F1C" : "#5BC99B";
        const bezel = isUrgent ? "#FF5A5F" : "#E8B83E";
        const needleDeg = fraction * 360;
        return (
          <div
            data-testid="gate-broken-timer"
            role="timer"
            aria-label={`Gate broken countdown: ${secs} seconds`}
            style={{
              position: "fixed",
              left: 20,
              bottom: 18,
              width: 104,
              height: 112,
              pointerEvents: "none",
              zIndex: 4,
              filter: `drop-shadow(0 6px 18px rgba(0,0,0,.55)) drop-shadow(0 0 10px ${isUrgent ? "rgba(255,90,95,.35)" : "rgba(232,184,62,.2)"})`,
            }}
          >
            <svg
              width="104"
              height="112"
              viewBox="0 0 104 112"
              style={{ display: "block", overflow: "visible" }}
            >
              {/* Stopwatch side pushers */}
              <g transform="rotate(-34 52 60)">
                <rect x="48" y="10" width="8" height="6" rx="2" fill={bezel} />
              </g>
              <g transform="rotate(34 52 60)">
                <rect x="48" y="10" width="8" height="6" rx="2" fill={bezel} />
              </g>
              {/* Top crown button */}
              <rect x="48.5" y="12" width="7" height="5" rx="1" fill="#9A7A22" />
              <rect x="43.5" y="5" width="17" height="8" rx="3" fill={bezel} />

              {/* Outer bezel & dark dial face */}
              <circle cx="52" cy="60" r="44.5" fill="#0B1426" stroke={bezel} strokeWidth="2.6" />
              <circle
                cx="52"
                cy="60"
                r="41.5"
                fill="none"
                stroke="rgba(255,255,255,.08)"
                strokeWidth="1"
              />

              {/* Background track */}
              <circle
                cx="52"
                cy="60"
                r={ringR}
                fill="none"
                stroke="rgba(255,255,255,.12)"
                strokeWidth="3.5"
              />

              {/* Remaining countdown arc */}
              <circle
                cx="52"
                cy="60"
                r={ringR}
                fill="none"
                stroke={accent}
                strokeWidth="3.5"
                strokeLinecap="round"
                strokeDasharray={ringC}
                strokeDashoffset={ringC * (1 - fraction)}
                transform="rotate(-90 52 60)"
                style={{ transition: "stroke-dashoffset 0.2s linear, stroke 0.2s ease" }}
              />

              {/* 60 tick marks around the dial */}
              {Array.from({ length: 60 }, (_, i) => {
                const major = i % 5 === 0;
                return (
                  <line
                    key={i}
                    x1="52"
                    y1={major ? 23.5 : 25.5}
                    x2="52"
                    y2={major ? 29 : 28}
                    stroke={
                      major
                        ? i === 0
                          ? "#E8B83E"
                          : "rgba(255,255,255,.65)"
                        : "rgba(185,194,232,.26)"
                    }
                    strokeWidth={major ? 1.5 : 0.9}
                    strokeLinecap="round"
                    transform={`rotate(${i * 6} 52 60)`}
                  />
                );
              })}

              {/* Subtle cardinal numerals */}
              <text
                x="52"
                y="37"
                textAnchor="middle"
                fill="#E8B83E"
                fontFamily={signFont}
                fontSize="7.5"
                fontWeight="700"
              >
                60
              </text>
              <text
                x="79"
                y="62.5"
                textAnchor="middle"
                fill="rgba(185,194,232,.55)"
                fontFamily={signFont}
                fontSize="7"
                fontWeight="600"
              >
                15
              </text>
              <text
                x="52"
                y="88.5"
                textAnchor="middle"
                fill="rgba(185,194,232,.55)"
                fontFamily={signFont}
                fontSize="7"
                fontWeight="600"
              >
                30
              </text>
              <text
                x="25"
                y="62.5"
                textAnchor="middle"
                fill="rgba(185,194,232,.55)"
                fontFamily={signFont}
                fontSize="7"
                fontWeight="600"
              >
                45
              </text>

              {/* Rotating clock needle (sweeps with exact second mark) */}
              <g
                transform={`rotate(${needleDeg} 52 60)`}
                style={{ transition: "transform 0.2s linear" }}
              >
                <line
                  x1="52"
                  y1="72"
                  x2="52"
                  y2="23"
                  stroke={isUrgent ? "#FF5A5F" : "#FF7A29"}
                  strokeWidth="2.4"
                  strokeLinecap="round"
                />
                <polygon
                  points="52,20 48.8,26.5 55.2,26.5"
                  fill={isUrgent ? "#FF5A5F" : "#FFD66B"}
                />
                <circle cx="52" cy="60" r="3.8" fill="#E8B83E" />
              </g>

              {/* Bold live countdown numeral (60, 59, 58, ...) */}
              <circle cx="52" cy="60" r="17.5" fill="rgba(11,20,38,.88)" />
              <text
                x="52"
                y="67.5"
                textAnchor="middle"
                fill={isUrgent ? "#FF7A7E" : "#FFD66B"}
                fontFamily={signFont}
                fontSize="23"
                fontWeight="700"
                style={{ fontVariantNumeric: "tabular-nums" }}
              >
                {secs}
              </text>
            </svg>
          </div>
        );
      })()}

      {showHowToPlay && (
        <aside
          aria-label="How to play"
          data-testid="how-to-play-card"
          style={{
            position: "fixed",
            right: 0,
            bottom: 0,
            width: 320,
            padding: "36px 18px 16px 36px",
            border: 0,
            borderRadius: 0,
            background:
              "radial-gradient(ellipse 105% 110% at 100% 100%, rgba(6,11,24,.94) 0%, rgba(9,16,33,.84) 46%, rgba(14,26,48,.42) 74%, rgba(20,37,58,0) 100%)",
            color: "#E8ECF8",
            fontFamily: bodyFont,
            pointerEvents: "auto",
            zIndex: 3,
          }}
        >
          {/* Faded hazard stripe accent */}
          <div
            aria-hidden="true"
            style={{
              height: 3,
              marginBottom: 10,
              borderRadius: 999,
              backgroundImage:
                "repeating-linear-gradient(-45deg, #E8B83E 0px, #E8B83E 9px, rgba(18,31,56,.15) 9px, rgba(18,31,56,.15) 18px)",
              maskImage: "linear-gradient(90deg, transparent 0%, #000 32%, #000 100%)",
              WebkitMaskImage:
                "linear-gradient(90deg, transparent 0%, #000 32%, #000 100%)",
            }}
          />

          {/* Header */}
          <div
            style={{
              display: "flex",
              alignItems: "flex-start",
              justifyContent: "space-between",
              marginBottom: 10,
            }}
          >
            <div>
              <div
                style={{
                  display: "flex",
                  alignItems: "center",
                  gap: 6,
                  fontFamily: signFont,
                  fontSize: 10.5,
                  fontWeight: 700,
                  letterSpacing: "0.14em",
                  textTransform: "uppercase",
                  color: "#E8B83E",
                  lineHeight: 1,
                }}
              >
                <span
                  aria-hidden="true"
                  style={{
                    width: 6,
                    height: 6,
                    borderRadius: "50%",
                    backgroundColor: "#5BC99B",
                    boxShadow: "0 0 8px #5BC99B",
                  }}
                />
                Pit Pass · How to Play
              </div>
              <div
                style={{
                  marginTop: 4,
                  fontFamily: displayFont,
                  fontSize: 17,
                  fontWeight: 700,
                  letterSpacing: "-0.02em",
                  color: "#FFFFFF",
                  lineHeight: 1.05,
                }}
              >
                Break the Gate
              </div>
            </div>

            <button
              type="button"
              aria-label="Close how to play"
              onClick={() => setShowHowToPlay(false)}
              style={{
                display: "inline-flex",
                alignItems: "center",
                justifyContent: "center",
                border: 0,
                background: "transparent",
                color: "#CBD4EE",
                cursor: "pointer",
                padding: 4,
                marginTop: -2,
                marginRight: -4,
                lineHeight: 0,
              }}
            >
              <X size={17} strokeWidth={2.2} />
            </button>
          </div>

          {/* 3-Step Visual Shortcut Strip */}
          <div
            style={{
              padding: "8px 0",
              display: "grid",
              gridTemplateColumns: "1fr auto 1fr auto 1fr",
              alignItems: "center",
              gap: 4,
              textAlign: "center",
            }}
          >
            <div style={{ display: "grid", justifyItems: "center", gap: 5 }}>
              <div
                style={{
                  width: 32,
                  height: 32,
                  borderRadius: "50%",
                  border: "2.5px solid #FF7A29",
                  backgroundColor: "#FFFFFF",
                  boxShadow: "0 0 12px rgba(0,212,255,.32)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                }}
              >
                <img
                  src={ADMIN_LOGO_SRC}
                  alt=""
                  aria-hidden="true"
                  style={{ width: 20, height: 20, objectFit: "contain" }}
                />
              </div>
              <div style={{ lineHeight: 1.15 }}>
                <div
                  style={{
                    fontFamily: signFont,
                    fontSize: 12,
                    fontWeight: 700,
                    color: "#FFFFFF",
                  }}
                >
                  Grab 5
                </div>
                <div style={{ fontSize: 10, color: "#94A3C8" }}>of 10 orbs</div>
              </div>
            </div>

            <ChevronRight size={13} strokeWidth={2.5} color="#4A5B82" />

            <div style={{ display: "grid", justifyItems: "center", gap: 5 }}>
              <div
                style={{
                  width: 32,
                  height: 32,
                  borderRadius: 9,
                  background: "linear-gradient(135deg, #FF7A29 0%, #FFB020 100%)",
                  boxShadow: "0 0 12px rgba(255,122,41,.38)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  color: "#0E1A45",
                }}
              >
                <Zap size={17} strokeWidth={2.6} />
              </div>
              <div style={{ lineHeight: 1.15 }}>
                <div
                  style={{
                    fontFamily: signFont,
                    fontSize: 12,
                    fontWeight: 700,
                    color: "#00D4FF",
                  }}
                >
                  Shift
                </div>
                <div style={{ fontSize: 10, color: "#94A3C8" }}>or Boost</div>
              </div>
            </div>

            <ChevronRight size={13} strokeWidth={2.5} color="#4A5B82" />

            <div style={{ display: "grid", justifyItems: "center", gap: 5 }}>
              <div
                style={{
                  width: 32,
                  height: 32,
                  borderRadius: 9,
                  background: "linear-gradient(135deg, #1E5A4C 0%, #5BC99B 100%)",
                  boxShadow: "0 0 12px rgba(91,201,155,.32)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  color: "#081A14",
                }}
              >
                <Timer size={17} strokeWidth={2.5} />
              </div>
              <div style={{ lineHeight: 1.15 }}>
                <div
                  style={{
                    fontFamily: signFont,
                    fontSize: 12,
                    fontWeight: 700,
                    color: "#5BC99B",
                    fontVariantNumeric: "tabular-nums",
                  }}
                >
                  60s Open
                </div>
                <div style={{ fontSize: 10, color: "#94A3C8" }}>everyone</div>
              </div>
            </div>
          </div>

          {/* Fading dashed separator */}
          <div
            aria-hidden="true"
            style={{
              height: 1,
              margin: "8px 0 10px",
              background:
                "linear-gradient(90deg, transparent 0%, rgba(185,194,232,.28) 28%, rgba(185,194,232,.22) 100%)",
            }}
          />

          {/* Tactile Keycap Controls */}
          <div
            style={{
              paddingBottom: 9,
              display: "flex",
              alignItems: "center",
              justifyContent: "space-between",
              gap: 8,
            }}
          >
            <div style={{ display: "grid", gap: 3 }}>
              <div style={{ display: "flex", gap: 3, alignItems: "center" }}>
                <kbd style={kbdStyle}>W</kbd>
                <kbd style={kbdStyle}>A</kbd>
                <kbd style={kbdStyle}>S</kbd>
                <kbd style={kbdStyle}>D</kbd>
              </div>
              <span
                style={{
                  fontSize: 10,
                  fontWeight: 600,
                  color: "#94A3C8",
                  letterSpacing: "0.02em",
                }}
              >
                Drive · Arrows / click
              </span>
            </div>

            <div style={{ display: "grid", gap: 3, justifyItems: "center" }}>
              <kbd style={{ ...kbdStyle, minWidth: 44 }}>Space</kbd>
              <span style={{ fontSize: 10, fontWeight: 600, color: "#94A3C8" }}>
                Drift
              </span>
            </div>

            <div style={{ display: "grid", gap: 3, justifyItems: "center" }}>
              <kbd style={kbdStyle}>H</kbd>
              <span style={{ fontSize: 10, fontWeight: 600, color: "#94A3C8" }}>
                Horn
              </span>
            </div>
          </div>

          {/* Footer note */}
          <div
            style={{
              fontSize: 11,
              color: "#9AA8CC",
              textAlign: "right",
            }}
          >
            Miss the gate? Orbs respawn
          </div>
        </aside>
      )}
    </div>
  );
}

export function AdminLoginPage({
  signIn,
  onSuccess,
  lobbyClient,
  lobbyFactory,
}: AdminLoginPageProps) {
  const isNarrow = useIsNarrowViewport();
  if (isNarrow) {
    return <MobileStackedLogin signIn={signIn} onSuccess={onSuccess} />;
  }
  return (
    <DriveLoginCanvas
      signIn={signIn}
      onSuccess={onSuccess}
      lobbyClient={lobbyClient}
      lobbyFactory={lobbyFactory}
    />
  );
}
