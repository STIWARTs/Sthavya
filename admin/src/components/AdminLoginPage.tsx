import { useEffect, useRef, useState } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";
import { Eye, EyeOff } from "lucide-react";
import {
  CAR_SLOTS,
  MAX_LOT_PLAYERS,
  createLoginLobby,
  getCarMTV,
  getCarSlot,
  type CarPosePayload,
  type LobbyMember,
  type LoginLobby,
  type LoginLobbyCallbacks,
} from "../utils/loginLobby";

const W = 1200;
const H = 750;
const MOBILE_BREAKPOINT = 800;
const POSE_INTERVAL_MS = 50;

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
  exiting: boolean;
  hornRing: number;
}

interface Coin {
  x: number;
  y: number;
  got?: 1;
}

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
    let lastOwnMsg = "Drive into a bay to type, or just click a field";
    let lastPoseSentAt = 0;
    let lastBumpFeedbackAt = 0;
    let lastSentMoving = false;
    let knownMemberIds = new Set<string>();
    let onlineMembers: LobbyMember[] = [];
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
    let earned = 0;
    let done = false;
    let bay: Bay | null = null;
    let coins: Coin[] = [];
    let cones: Cone[] = [];
    let conf: Confetti[] = [];
    let keys: Record<string, 1> = {};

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

    const sendPoseNow = (drifting = false, exiting = false) => {
      if (!lobby || lotFull) return;
      lobby.publishPose({
        slot: mySlot,
        x: car.x,
        y: car.y,
        a: car.a,
        vx: car.vx,
        vy: car.vy,
        drifting,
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
        onlineMembers = members;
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
          sendPoseNow(false, gate === "open");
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
      earned = 0;
      done = false;
      bay = null;
      hasMoved = false;
      isAuthAutoDriving = false;
      conf = [];
      coins = [
        [470, 200],
        [730, 200],
        [60, 450],
        [1140, 450],
        [340, 520],
        [860, 520],
        [380, 690],
        [820, 690],
      ].map(([x, y]) => ({ x, y }));
      cones = [
        [420, 590],
        [465, 630],
        [735, 630],
        [780, 590],
      ].map(([x, y]) => ({ x, y, vx: 0, vy: 0 }));
      E.value = "";
      P.value = "";
      sk?.clearRect(0, 0, skid.width, skid.height);
      say("Drive into a bay to type, or just click a field");
      sendPoseNow(false, false);
    };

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
      path = [[x, Math.max(y, 320)]];
      if (y < 320 && (x < 500 || x > 700)) path = [[x, y]];
    };

    const focusListeners = BAYS.map((b) => {
      const listener = () => {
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

    const check = () => {
      if (!E.value || !E.checkValidity() || P.value.length < 6) {
        fail("Enter a valid email and a password of 6+ characters");
        return;
      }
      gate = "checking";
      path = [];
      say("Checking your pass…");
      signInRef.current(E.value, P.value).then(
        (ok) => {
          if (!mounted) return;
          if (!ok) {
            fail("Wrong email or password");
            return;
          }
          const mySpec = getCarSlot(mySlot);
          gate = "open";
          say("Gate open. Welcome, admin!");
          path = [
            [600, 320],
            [600, -90],
          ];
          beep(660);
          scheduleChime(() => beep(990, 0.25), 150);
          spawnConfetti(mySlot === 0 ? undefined : mySpec.color);
          // Notify other cars to celebrate WITHOUT sharing email or password
          if (!lotFull) lobby?.publishCelebrate(mySlot);
          sendPoseNow(false, true);
        },
        () => {
          if (!mounted) return;
          fail("Could not reach the server");
        },
      );
    };

    const getOccupiedRemoteSlots = (): Set<number> => {
      const set = new Set<number>();
      for (const r of remoteCars.values()) set.add(r.slot);
      return set;
    };

    const update = (dt: number) => {
      const now = performance.now();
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
        f = (f + (up * 620 - dn * 420) * dt) * Math.pow(0.98, dt * 60);
        l *= Math.pow(keys.Space ? 0.96 : 0.8, dt * 60);
        car.a +=
          turn *
          (keys.Space ? 4.2 : 3) *
          dt *
          Math.max(-1, Math.min(1, f / 140));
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

        // Static gate walls (unoccupied parked cars use exact OBB collision below)
        const walls: Array<[number, number, number, number]> = [
          [520, 0, 20, 280],
          [660, 0, 20, 280],
        ];
        if (gate !== "open") walls.push([540, 262, 120, 16]);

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

        // Exact full-body rotated OBB collision against unoccupied parked cars & live remote cars
        const occupiedRemoteSlots = getOccupiedRemoteSlots();
        const resolveCarHit = (
          tx: number,
          ty: number,
          ta: number,
          tvx: number,
          tvy: number,
          remoteId?: string,
        ) => {
          const mtv = getCarMTV(car.x, car.y, car.a, tx, ty, ta);
          if (!mtv) return;

          car.x += mtv.ux * mtv.overlap;
          car.y += mtv.uy * mtv.overlap;

          const rvx = car.vx - tvx;
          const rvy = car.vy - tvy;
          const vn = rvx * mtv.ux + rvy * mtv.uy;
          if (vn < 0) {
            const bounce = (remoteId ? 1.35 : 1.45) * vn;
            car.vx -= bounce * mtv.ux;
            car.vy -= bounce * mtv.uy;
            if (vn < -55) {
              const now = performance.now();
              if (now - lastBumpFeedbackAt > 350) {
                lastBumpFeedbackAt = now;
                shake = calm ? 0 : Math.min(10, 4 + Math.abs(vn) / 60);
                beep(remoteId ? 115 : 95, 0.09, 0.04);
              }
              if (remoteId && !lotFull) {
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

        for (const spec of CAR_SLOTS) {
          if (spec.slot === mySlot || occupiedRemoteSlots.has(spec.slot)) continue;
          resolveCarHit(spec.spawnX, spec.spawnY, spec.spawnAngle, 0, 0);
        }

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
      }

      if (
        gate === "closed" &&
        Math.abs(car.x - 600) < 55 &&
        car.y < 325 &&
        car.y > 200 &&
        Math.sin(car.a) < -0.7
      ) {
        check();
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
      }
      if (ownHornRing > 0) ownHornRing = Math.max(0, ownHornRing - dt * 1.8);

      // Broadcast own car position throttled to ~20 Hz while moving (plus stop edge)
      const isMoving =
        path.length > 0 ||
        Math.hypot(car.vx, car.vy) > 4 ||
        Boolean(up || dn || turn) ||
        gate === "open";
      if ((isMoving || lastSentMoving) && now - lastPoseSentAt >= POSE_INTERVAL_MS) {
        lastPoseSentAt = now;
        lastSentMoving = isMoving;
        sendPoseNow(driftingNow, gate === "open");
      }

      for (const o of coins) {
        if (!o.got && Math.hypot(car.x - o.x, car.y - o.y) < 42) {
          o.got = 1;
          earned += 10;
          beep(880, 0.08);
        }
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

      text("STHAVYA ADMIN", 600, 505, 58, "#fff");
      text("Park your details. Drive into the gate to sign in.", 600, 540, 19, "#B9C2E8");
      text(
        "↑ ↓ ← → or WASD drive · Space drift · H horn · click to auto-drive",
        600,
        568,
        15,
        "#7F8BC0",
      );

      for (const x of [520, 660]) box(x, 0, 20, 280, "#E8B83E", 6);
      text("DASHBOARD", 600, 70, 17, "#fff");
      text("▲", 600, 45, 26, "#5BC99B");

      g.save();
      g.translate(542, 270);
      g.rotate((-arm * Math.PI) / 2);
      box(0, -8, 118, 16, "#fff", 8);
      for (let x = 20; x < 110; x += 36) box(x, -8, 18, 16, "#FF4D4F");
      g.restore();

      disc(530, 270, 19, "#14253A");
      disc(530, 270, 10, E.value && E.checkValidity() ? "#5BC99B" : "#C8554D");
      disc(670, 270, 19, "#14253A");
      disc(670, 270, 10, P.value.length >= 6 ? "#5BC99B" : "#C8554D");

      for (const o of coins) {
        if (!o.got) {
          const w = 1 + Math.sin(t / 250 + o.x) * 0.12;
          disc(o.x, o.y, 17 * w, "#E8B83E");
          text("₹", o.x, o.y + 7, 20, "#14253A");
        }
      }

      for (const o of cones) {
        disc(o.x, o.y, 15, "#FF7A29");
        disc(o.x, o.y, 9, "#fff");
        disc(o.x, o.y, 4, "#FF7A29");
      }

      // Draw unoccupied parked cars
      const occupiedRemoteSlots = getOccupiedRemoteSlots();
      for (const spec of CAR_SLOTS) {
        if (spec.slot === mySlot || occupiedRemoteSlots.has(spec.slot)) continue;
        drawCar(spec.spawnX, spec.spawnY, spec.spawnAngle, spec.color);
      }

      // Draw live remote players' cars
      for (const r of remoteCars.values()) {
        const spec = getCarSlot(r.slot);
        drawHornRing(r.x, r.y, r.hornRing, spec.color);
        drawCar(r.x, r.y, r.a, spec.color);
        drawCarLabel(r.x, r.y, spec.name.toUpperCase(), spec.color);
      }

      // Draw your own car on top
      const mySpec = getCarSlot(mySlot);
      drawHornRing(car.x, car.y, ownHornRing, mySpec.color);
      drawCar(car.x, car.y, car.a, mySpec.color);
      if (remoteCars.size > 0 || mySlot !== 0) {
        drawCarLabel(car.x, car.y, `YOU · ${mySpec.name.toUpperCase()}`, mySpec.color);
      }

      for (const q of conf) box(q.x, q.y, 8, 12, q.c, 2);
      text(`₹ ${earned} earned`, viewLeft + 85, viewTop + 42, 22, "#E8B83E");

      // Top-right live lobby indicator (5 slot dots + count)
      const activeSlots = new Set<number>();
      if (!lotFull) activeSlots.add(mySlot);
      for (const m of onlineMembers) {
        if (m.slot !== null) activeSlots.add(m.slot);
      }
      const pillW = lotFull ? 198 : 164;
      const pillX = viewRight - pillW - 18;
      const pillY = viewTop + 18;
      box(pillX, pillY, pillW, 34, "rgba(14,26,69,.78)", 17);
      for (let i = 0; i < MAX_LOT_PLAYERS; i++) {
        const spec = CAR_SLOTS[i];
        const dx = pillX + 20 + i * 16;
        const isOnline = activeSlots.has(i);
        g.save();
        g.globalAlpha = isOnline ? 1 : 0.28;
        disc(dx, pillY + 17, isOnline ? 5.5 : 4.5, spec.color);
        g.restore();
      }
      const statusLabel = lotFull
        ? "Lot full · solo"
        : `${Math.max(1, activeSlots.size)}/${MAX_LOT_PLAYERS} live`;
      text(statusLabel, pillX + 94 + (pillW - 94) / 2, pillY + 21.5, 13, "#FFFFFF");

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
              pointerEvents: "auto",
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
              pointerEvents: "auto",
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
              left: 520,
              width: 160,
              top: 702,
              padding: 10,
              border: 0,
              borderRadius: 10,
              backgroundColor: "#F5B800",
              color: "#0E1A45",
              fontWeight: 700,
              fontSize: 15,
              cursor: "pointer",
              pointerEvents: "auto",
            }}
          >
            Auto-park ⏎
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
