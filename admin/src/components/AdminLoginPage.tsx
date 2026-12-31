import { useEffect, useRef, useState } from "react";
import { Eye, EyeOff } from "lucide-react";

const W = 1200;
const H = 750;
const MOBILE_BREAKPOINT = 800;

const PARKED: ReadonlyArray<[number, number, string]> = [
  [60, 590, "#2EC4B6"],
  [180, 590, "#FF7A59"],
  [940, 590, "#5B8DEF"],
  [1060, 590, "#F2F3F7"],
];

interface CarState {
  x: number;
  y: number;
  a: number;
  vx: number;
  vy: number;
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
}

const inputBaseStyle: React.CSSProperties = {
  display: "block",
  boxSizing: "border-box",
  width: "100%",
  marginTop: 4,
  padding: 12,
  border: "3px solid #fff",
  borderRadius: 10,
  fontSize: 17,
  backgroundColor: "#fff",
  color: "#0E1A45",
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
  color: "#0E1A45",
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
      style={{
        minHeight: "100vh",
        backgroundColor: "#0E1A45",
        fontFamily: "Hind, system-ui, sans-serif",
        color: "#fff",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        padding: 24,
      }}
    >
      <div style={{ width: "100%", maxWidth: 400 }}>
        <h1
          style={{
            margin: 0,
            textAlign: "center",
            fontSize: 34,
            fontWeight: 700,
            letterSpacing: "0.01em",
            fontFamily: "Hind, system-ui, sans-serif",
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
              className="sthavya-drive-input"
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
                className="sthavya-drive-input"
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
                color: isError ? "#FFD66B" : "#2FE07A",
              }}
            >
              {status}
            </div>
          )}

          <button
            type="submit"
            disabled={submitting}
            style={{
              width: "100%",
              padding: 12,
              border: 0,
              borderRadius: 10,
              backgroundColor: "#F5B800",
              color: "#0E1A45",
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

function DriveLoginCanvas({ signIn, onSuccess }: AdminLoginPageProps) {
  const stageRef = useRef<HTMLDivElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const emailRef = useRef<HTMLInputElement>(null);
  const passwordRef = useRef<HTMLInputElement>(null);
  const formRef = useRef<HTMLFormElement>(null);
  const msgRef = useRef<HTMLDivElement>(null);

  const signInRef = useRef(signIn);
  const onSuccessRef = useRef(onSuccess);
  signInRef.current = signIn;
  onSuccessRef.current = onSuccess;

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
    const fit = () => {
      const scale = Math.min(window.innerWidth / W, window.innerHeight / H);
      stage.style.transform = `scale(${scale}) translate(-50%,-50%)`;
    };
    window.addEventListener("resize", fit);
    fit();

    const calm =
      typeof window.matchMedia === "function"
        ? window.matchMedia("(prefers-reduced-motion:reduce)").matches
        : false;

    const skid = document.createElement("canvas");
    skid.width = W;
    skid.height = H;
    const sk = skid.getContext("2d");

    const BAYS: Bay[] = [
      { x: 120, y: 140, i: E, n: "① EMAIL" },
      { x: 780, y: 140, i: P, n: "② PASSWORD" },
    ];

    let mounted = true;
    let rafId = 0;
    let redirectTimer: number | null = null;
    let chimeTimer: number | null = null;
    let ac: AudioContext | null = null;

    let car: CarState = { x: 600, y: 640, a: -Math.PI / 2, vx: 0, vy: 0 };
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
      msg.textContent = t;
    };

    const beep = (f: number, d = 0.12) => {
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
        v.gain.value = 0.05;
        o.connect(v).connect(ac.destination);
        o.start();
        o.stop(ac.currentTime + d);
      } catch {
        // Ignore audio errors when autoplay is blocked
      }
    };

    const clearTimers = () => {
      if (redirectTimer !== null) {
        window.clearTimeout(redirectTimer);
        redirectTimer = null;
      }
      if (chimeTimer !== null) {
        window.clearTimeout(chimeTimer);
        chimeTimer = null;
      }
    };

    const reset = () => {
      clearTimers();
      car = { x: 600, y: 640, a: -Math.PI / 2, vx: 0, vy: 0 };
      path = [];
      gate = "closed";
      arm = 0;
      earned = 0;
      done = false;
      bay = null;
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
      sk?.clearRect(0, 0, W, H);
      say("Drive into a bay to type, or just click a field");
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
      if (/Arrow|Space/.test(e.code)) e.preventDefault();
      if (e.code === "KeyH") {
        beep(310, 0.35);
        beep(390, 0.35);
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
      const r = cv.getBoundingClientRect();
      const x = ((e.clientX - r.left) * W) / r.width;
      const y = ((e.clientY - r.top) * H) / r.height;
      path = [[x, Math.max(y, 320)]];
      if (y < 320 && (x < 500 || x > 700)) path = [[x, y]];
    };

    const focusListeners = BAYS.map((b) => {
      const listener = () => {
        keys = {};
        if (!done && bay !== b) {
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
          gate = "open";
          say("Gate open. Welcome, admin!");
          path = [
            [600, 320],
            [600, -90],
          ];
          beep(660);
          chimeTimer = window.setTimeout(() => {
            if (mounted) beep(990, 0.25);
          }, 150);
          if (!calm) {
            for (let i = 0; i < 160; i++) {
              conf.push({
                x: 600,
                y: 270,
                vx: (Math.random() - 0.5) * 700,
                vy: -Math.random() * 500,
                c: ["#F5B800", "#2FE07A", "#FF7A59", "#5B8DEF"][i % 4],
              });
            }
          }
        },
        () => {
          if (!mounted) return;
          fail("Could not reach the server");
        },
      );
    };

    const update = (dt: number) => {
      const K = (a: string, b: string) => (keys[a] || keys[b] ? 1 : 0);
      const up = K("ArrowUp", "KeyW");
      const dn = K("ArrowDown", "KeyS");
      const turn = K("ArrowRight", "KeyD") - K("ArrowLeft", "KeyA");

      if ((up || dn || turn) && gate === "closed") path = [];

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

        if (sk && (Math.abs(l) > 35 || (keys.Space && Math.abs(f) > 90))) {
          sk.fillStyle = "rgba(0,0,0,.3)";
          for (const o of [-18, 18]) {
            sk.fillRect(
              car.x - c * 26 - s * o - 3,
              car.y - s * 26 + c * o - 3,
              6,
              6,
            );
          }
        }

        const walls: Array<[number, number, number, number]> = [
          [520, 0, 20, 280],
          [660, 0, 20, 280],
          ...PARKED.map(([x, y]): [number, number, number, number] => [
            x,
            y,
            80,
            140,
          ]),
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

        car.x = Math.max(30, Math.min(W - 30, car.x));
        car.y = Math.max(30, Math.min(H - 30, car.y));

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

      if (gate === "open") {
        arm = Math.min(1, arm + dt * 2.5);
        if (!done && car.y < -60) {
          done = true;
          say("Signed in ✓  Click anywhere to replay");
          redirectTimer = window.setTimeout(() => {
            if (mounted) onSuccessRef.current();
          }, 1000);
        }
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
        if (o.x < 15 || o.x > W - 15) o.vx *= -1;
        if (o.y < 15 || o.y > H - 15) o.vy *= -1;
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
        g.font = `700 ${size}px Hind,system-ui,sans-serif`;
        g.textAlign = "center";
        g.fillText(label, x, y);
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

      g.save();
      if (shake > 0.5) {
        g.translate((Math.random() - 0.5) * shake, (Math.random() - 0.5) * shake);
        shake *= 0.88;
      }

      box(-20, -20, W + 40, H + 40, "#18234F");
      for (let x = 20; x < W; x += 80) {
        box(x, 456, 40, 5, "rgba(255,255,255,.12)");
      }
      g.drawImage(skid, 0, 0);

      g.save();
      g.translate(car.x, car.y);
      g.rotate(car.a);
      const beam = g.createLinearGradient(40, 0, 230, 0);
      beam.addColorStop(0, "rgba(255,240,170,.35)");
      beam.addColorStop(1, "rgba(255,240,170,0)");
      g.fillStyle = beam;
      g.beginPath();
      g.moveTo(40, -14);
      g.lineTo(230, -70);
      g.lineTo(230, 70);
      g.lineTo(40, 14);
      g.fill();
      g.restore();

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
        g.strokeStyle = ok ? "#2FE07A" : "#fff";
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

      for (const x of [520, 660]) box(x, 0, 20, 280, "#F5B800", 6);
      text("DASHBOARD", 600, 70, 17, "#fff");
      text("▲", 600, 45, 26, "#2FE07A");

      g.save();
      g.translate(542, 270);
      g.rotate((-arm * Math.PI) / 2);
      box(0, -8, 118, 16, "#fff", 8);
      for (let x = 20; x < 110; x += 36) box(x, -8, 18, 16, "#FF4D4F");
      g.restore();

      disc(530, 270, 19, "#0E1A45");
      disc(530, 270, 10, E.value && E.checkValidity() ? "#2FE07A" : "#FF4D4F");
      disc(670, 270, 19, "#0E1A45");
      disc(670, 270, 10, P.value.length >= 6 ? "#2FE07A" : "#FF4D4F");

      for (const o of coins) {
        if (!o.got) {
          const w = 1 + Math.sin(t / 250 + o.x) * 0.12;
          disc(o.x, o.y, 17 * w, "#F5B800");
          text("₹", o.x, o.y + 7, 20, "#0E1A45");
        }
      }

      for (const o of cones) {
        disc(o.x, o.y, 15, "#FF7A29");
        disc(o.x, o.y, 9, "#fff");
        disc(o.x, o.y, 4, "#FF7A29");
      }

      for (const [x, y, c] of PARKED) drawCar(x + 40, y + 70, -Math.PI / 2, c);
      drawCar(car.x, car.y, car.a, "#F5B800");

      for (const q of conf) box(q.x, q.y, 8, 12, q.c, 2);
      text(`₹ ${earned} earned`, 85, 42, 22, "#F5B800");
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
        backgroundColor: "#0E1A45",
        fontFamily: "Hind, system-ui, sans-serif",
        color: "#fff",
      }}
    >
      <div
        ref={stageRef}
        style={{
          position: "absolute",
          left: "50%",
          top: "50%",
          width: W,
          height: H,
          transformOrigin: "0 0",
        }}
      >
        <canvas
          ref={canvasRef}
          width={W}
          height={H}
          style={{ position: "absolute", inset: 0, touchAction: "none" }}
        />

        <form ref={formRef} noValidate>
          <label
            style={{
              position: "absolute",
              top: 322,
              left: 120,
              width: 300,
              fontWeight: 700,
            }}
          >
            Email
            <input
              ref={emailRef}
              type="email"
              name="email"
              autoComplete="username"
              required
              className="sthavya-drive-input"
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
            }}
          >
            Password
            <div style={{ position: "relative", marginTop: 4 }}>
              <input
                ref={passwordRef}
                type={showPassword ? "text" : "password"}
                name="password"
                autoComplete="current-password"
                className="sthavya-drive-input"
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

export function AdminLoginPage({ signIn, onSuccess }: AdminLoginPageProps) {
  const isNarrow = useIsNarrowViewport();
  if (isNarrow) {
    return <MobileStackedLogin signIn={signIn} onSuccess={onSuccess} />;
  }
  return <DriveLoginCanvas signIn={signIn} onSuccess={onSuccess} />;
}
