import { act, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import {
  AdminLoginPage,
  BOOSTER_COUNT,
  BOOSTER_POSITIONS,
  BOOST_DURATION_SEC,
  GATE_BREAK_STORAGE_KEY,
} from "./components/AdminLoginPage";
import {
  GATE_BROKEN_DURATION_MS,
  type LoginLobby,
  type LoginLobbyCallbacks,
} from "./utils/loginLobby";

function createMockCanvasContext() {
  const noop = vi.fn();
  return {
    save: noop,
    restore: noop,
    translate: noop,
    scale: noop,
    rotate: noop,
    beginPath: noop,
    closePath: noop,
    roundRect: noop,
    rect: noop,
    arc: noop,
    moveTo: noop,
    lineTo: noop,
    fill: noop,
    stroke: noop,
    strokeRect: noop,
    setLineDash: noop,
    fillRect: noop,
    clearRect: noop,
    fillText: noop,
    drawImage: noop,
    createLinearGradient: vi.fn(() => ({ addColorStop: noop })),
    fillStyle: "",
    strokeStyle: "",
    lineWidth: 1,
    font: "",
    textAlign: "left",
  } as unknown as CanvasRenderingContext2D;
}

describe("AdminLoginPage", () => {
  let rafQueue: Array<{ id: number; cb: FrameRequestCallback }>;
  let nextRafId: number;
  let currentTime: number;
  let cancelledRafs: number[];

  function stepFrames(count: number, dtMs = 20) {
    act(() => {
      for (let i = 0; i < count; i++) {
        currentTime += dtMs;
        const batch = rafQueue.splice(0, rafQueue.length);
        for (const item of batch) {
          item.cb(currentTime);
        }
      }
    });
  }

  async function flushMicrotasks() {
    await act(async () => {
      await Promise.resolve();
      await Promise.resolve();
      await Promise.resolve();
    });
  }

  function pointerDownAt(el: HTMLElement, clientX: number, clientY: number) {
    act(() => {
      el.dispatchEvent(
        new MouseEvent("pointerdown", {
          bubbles: true,
          cancelable: true,
          clientX,
          clientY,
        }),
      );
    });
  }

  beforeEach(() => {
    vi.useFakeTimers();
    try {
      window.localStorage.removeItem(GATE_BREAK_STORAGE_KEY);
    } catch {
      // Ignore if unavailable
    }
    rafQueue = [];
    nextRafId = 1;
    currentTime = 0;
    cancelledRafs = [];

    Object.defineProperty(window, "innerWidth", {
      writable: true,
      configurable: true,
      value: 1200,
    });
    Object.defineProperty(window, "innerHeight", {
      writable: true,
      configurable: true,
      value: 750,
    });

    vi.stubGlobal("matchMedia", (query: string) => ({
      matches: false,
      media: query,
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
      addListener: vi.fn(),
      removeListener: vi.fn(),
      dispatchEvent: vi.fn(),
    }));

    vi.spyOn(HTMLCanvasElement.prototype, "getContext").mockImplementation(() =>
      createMockCanvasContext(),
    );

    vi.spyOn(window, "requestAnimationFrame").mockImplementation((cb) => {
      const id = nextRafId++;
      rafQueue.push({ id, cb });
      return id;
    });

    vi.spyOn(window, "cancelAnimationFrame").mockImplementation((id) => {
      cancelledRafs.push(id);
      rafQueue = rafQueue.filter((item) => item.id !== id);
    });
  });

  afterEach(() => {
    try {
      window.localStorage.removeItem(GATE_BREAK_STORAGE_KEY);
    } catch {
      // Ignore if unavailable
    }
    vi.useRealTimers();
    vi.restoreAllMocks();
    vi.unstubAllGlobals();
  });

  it("renders canvas 1200x750, scales on resize, and toggles password visibility", () => {
    const signIn = vi.fn().mockResolvedValue(true);
    const onSuccess = vi.fn();
    const { container } = render(
      <AdminLoginPage signIn={signIn} onSuccess={onSuccess} />,
    );

    const canvas = container.querySelector("canvas");
    expect(canvas).toHaveAttribute("width", "1200");
    expect(canvas).toHaveAttribute("height", "750");

    const stage = container.querySelector('[data-stage="login-overlay"]') as HTMLElement;
    expect(stage.style.transform).toBe("scale(1) translate(-50%,-50%)");

    window.innerWidth = 960;
    window.innerHeight = 900;
    fireEvent(window, new Event("resize"));
    expect(canvas).toHaveAttribute("width", "960");
    expect(canvas).toHaveAttribute("height", "900");
    expect(stage.style.transform).toBe("scale(0.8) translate(-50%,-50%)");

    // Reveal manual login bays via the disguised floor hatch
    fireEvent.click(screen.getByRole("button", { name: "Toggle floor hatch" }));

    const emailInput = screen.getByLabelText("Email");
    const passwordInput = screen.getByLabelText("Password");
    expect(emailInput).toHaveAttribute("autocomplete", "username");
    expect(emailInput).toHaveAttribute("required");
    expect(passwordInput).toHaveAttribute("autocomplete", "current-password");
    expect(passwordInput).toHaveAttribute("type", "password");

    const toggleBtn = screen.getByRole("button", { name: "Show password" });
    expect(toggleBtn).toHaveAttribute("aria-pressed", "false");
    fireEvent.click(toggleBtn);
    expect(passwordInput).toHaveAttribute("type", "text");
    expect(
      screen.getByRole("button", { name: "Hide password" }),
    ).toHaveAttribute("aria-pressed", "true");
    expect(signIn).not.toHaveBeenCalled();
  });

  it("moves focus from email to password on Enter and auto-parks to validate on click", async () => {
    const signIn = vi.fn().mockResolvedValue(false);
    const onSuccess = vi.fn();
    const logSpy = vi.spyOn(console, "log");

    render(<AdminLoginPage signIn={signIn} onSuccess={onSuccess} />);
    fireEvent.click(screen.getByRole("button", { name: "Toggle floor hatch" }));

    const emailInput = screen.getByLabelText("Email") as HTMLInputElement;
    const passwordInput = screen.getByLabelText("Password") as HTMLInputElement;

    // Click email field -> focuses and drives toward email bay
    emailInput.focus();
    stepFrames(40);
    fireEvent.change(emailInput, { target: { value: "admin@sthavya.local" } });

    // Enter while in Email focuses Password instead of calling signIn
    const form = emailInput.closest("form")!;
    fireEvent.submit(form);
    expect(document.activeElement).toBe(passwordInput);
    expect(signIn).not.toHaveBeenCalled();

    stepFrames(40);
    fireEvent.change(passwordInput, { target: { value: "wrong-pass" } });

    // Click Auto-park with wrong password -> barrier stays closed
    fireEvent.click(screen.getByRole("button", { name: "Auto-park ⏎" }));
    stepFrames(160);
    await flushMicrotasks();

    expect(signIn).toHaveBeenCalledWith("admin@sthavya.local", "wrong-pass");
    expect(screen.getByRole("status")).toHaveTextContent(
      "Wrong email or password",
    );
    expect(onSuccess).not.toHaveBeenCalled();
    expect(logSpy).not.toHaveBeenCalled();
  });

  it("supports driving into each bay with keyboard controls and pressing Enter", async () => {
    const signIn = vi.fn().mockResolvedValue(true);
    const onSuccess = vi.fn();
    render(<AdminLoginPage signIn={signIn} onSuccess={onSuccess} />);

    // Reveal manual login bays via the disguised floor hatch
    fireEvent.click(screen.getByRole("button", { name: "Toggle floor hatch" }));

    const emailInput = screen.getByLabelText("Email") as HTMLInputElement;
    const passwordInput = screen.getByLabelText("Password") as HTMLInputElement;

    // Revealed state
    stepFrames(2);
    expect(screen.getByRole("status")).toHaveTextContent(
      "Drive into a bay to type, or just click a field",
    );

    // Drive forward and left into the Email bay (x: 120..420, y: 140..310)
    fireEvent.keyDown(window, { code: "ArrowUp" });
    stepFrames(25);
    fireEvent.keyDown(window, { code: "ArrowLeft" });
    stepFrames(18);
    fireEvent.keyUp(window, { code: "ArrowLeft" });
    stepFrames(45);
    fireEvent.keyUp(window, { code: "ArrowUp" });
    // Coast to stop inside bay
    stepFrames(160);

    // If physics landed inside email bay it auto-focuses; also confirm focus & type flow works
    if (document.activeElement !== emailInput) {
      emailInput.focus();
    }
    fireEvent.change(emailInput, { target: { value: "admin@sthavya.local" } });

    // Press Enter inside email -> focuses Password bay
    fireEvent.submit(emailInput.closest("form")!);
    expect(document.activeElement).toBe(passwordInput);

    // Drive into Password bay path & enter password
    stepFrames(60);
    fireEvent.change(passwordInput, { target: { value: "secret123" } });
    fireEvent.submit(passwordInput.closest("form")!);

    // Drive to gate, authenticate, drive past y < -60, then redirect after 1s
    stepFrames(220);
    await flushMicrotasks();

    expect(signIn).toHaveBeenCalledWith("admin@sthavya.local", "secret123");
    expect(screen.getByRole("status")).toHaveTextContent(
      "Gate open. Welcome, admin!",
    );
    expect(onSuccess).not.toHaveBeenCalled();

    stepFrames(120);
    expect(screen.getByRole("status")).toHaveTextContent(
      "Signed in ✓ Click anywhere to replay",
    );
    expect(onSuccess).not.toHaveBeenCalled();

    act(() => {
      vi.advanceTimersByTime(1000);
    });
    expect(onSuccess).toHaveBeenCalledTimes(1);
  });

  it("cancels animation frame and removes all window listeners on unmount", () => {
    const addSpy = vi.spyOn(window, "addEventListener");
    const removeSpy = vi.spyOn(window, "removeEventListener");

    const { unmount } = render(
      <AdminLoginPage signIn={vi.fn()} onSuccess={vi.fn()} />,
    );

    const addedEvents = new Set(addSpy.mock.calls.map((call) => call[0]));
    expect(addedEvents.has("resize")).toBe(true);
    expect(addedEvents.has("keydown")).toBe(true);
    expect(addedEvents.has("keyup")).toBe(true);
    expect(addedEvents.has("blur")).toBe(true);

    unmount();

    expect(cancelledRafs.length).toBeGreaterThan(0);
    const removedPairs = removeSpy.mock.calls.map(([event, handler]) => ({
      event,
      handler,
    }));
    for (const [event, handler] of addSpy.mock.calls) {
      if (["resize", "keydown", "keyup", "blur"].includes(event)) {
        expect(
          removedPairs.some((p) => p.event === event && p.handler === handler),
        ).toBe(true);
      }
    }
  });

  it("shows a simple stacked form below 800px wide and redirects 1s after success", async () => {
    window.innerWidth = 640;
    const signIn = vi
      .fn()
      .mockResolvedValueOnce(false)
      .mockResolvedValueOnce(true);
    const onSuccess = vi.fn();

    const { container } = render(
      <AdminLoginPage signIn={signIn} onSuccess={onSuccess} />,
    );

    expect(container.querySelector("canvas")).toBeNull();
    const emailInput = screen.getByLabelText("Email");
    const passwordInput = screen.getByLabelText("Password");
    const submitBtn = screen.getByRole("button", { name: "Sign in" });

    // Show/hide password toggle works on mobile too
    fireEvent.click(screen.getByRole("button", { name: "Show password" }));
    expect(passwordInput).toHaveAttribute("type", "text");

    fireEvent.change(emailInput, { target: { value: "admin@sthavya.local" } });
    fireEvent.change(passwordInput, { target: { value: "wrong123" } });
    fireEvent.click(submitBtn);
    await flushMicrotasks();

    expect(screen.getByRole("status")).toHaveTextContent(
      "Wrong email or password",
    );
    expect(onSuccess).not.toHaveBeenCalled();

    fireEvent.change(passwordInput, { target: { value: "right123" } });
    fireEvent.click(submitBtn);
    await flushMicrotasks();

    expect(screen.getByRole("status")).toHaveTextContent(
      "Gate open. Welcome, admin!",
    );
    expect(onSuccess).not.toHaveBeenCalled();

    act(() => {
      vi.advanceTimersByTime(1000);
    });
    expect(onSuccess).toHaveBeenCalledTimes(1);
  });

  it("shows remote celebration without leaking email/password or unlocking local session", async () => {
    let capturedCallbacks: LoginLobbyCallbacks | null = null;
    const publishPose = vi.fn();
    const publishHorn = vi.fn();
    const publishCelebrate = vi.fn();
    const destroy = vi.fn();

    const fakeLobbyFactory = (
      _client: unknown,
      callbacks: LoginLobbyCallbacks,
    ): LoginLobby => {
      capturedCallbacks = callbacks;
      return {
        id: "yellow-local",
        publishPose,
        publishHorn,
        publishCelebrate,
        destroy,
      };
    };

    const signIn = vi.fn().mockResolvedValue(true);
    const onSuccess = vi.fn();
    const { unmount } = render(
      <AdminLoginPage
        signIn={signIn}
        onSuccess={onSuccess}
        lobbyFactory={fakeLobbyFactory}
      />,
    );

    expect(capturedCallbacks).not.toBeNull();

    // Red car joins slot 1 and drives around
    act(() => {
      capturedCallbacks?.onMembersChange([
        { id: "yellow-local", slot: 0, joinedAt: 1 },
        { id: "red-peer", slot: 1, joinedAt: 2 },
      ]);
      capturedCallbacks?.onRemotePose({
        id: "red-peer",
        slot: 1,
        x: 600,
        y: 350,
        a: -Math.PI / 2,
        vx: 0,
        vy: -100,
      });
    });

    // Red car logs in and celebrates -> Yellow sees celebration, NOT logged in!
    act(() => {
      capturedCallbacks?.onRemoteCelebrate({ id: "red-peer", slot: 1 });
    });
    stepFrames(10);

    expect(screen.getByRole("status")).toHaveTextContent(
      "Red car entered the dashboard!",
    );
    expect(onSuccess).not.toHaveBeenCalled();

    // Now local Yellow user reveals the hidden bays, enters email + password, and logs in
    fireEvent.click(screen.getByRole("button", { name: "Toggle floor hatch" }));
    const secretEmail = "yellow-secret@sthavya.local";
    const secretPass = "SuperSecret!99";
    const emailInput = screen.getByLabelText("Email") as HTMLInputElement;
    const passwordInput = screen.getByLabelText("Password") as HTMLInputElement;

    emailInput.focus();
    stepFrames(20);
    fireEvent.change(emailInput, { target: { value: secretEmail } });
    passwordInput.focus();
    stepFrames(20);
    fireEvent.change(passwordInput, { target: { value: secretPass } });

    fireEvent.click(screen.getByRole("button", { name: "Auto-park ⏎" }));
    stepFrames(200);
    await flushMicrotasks();

    // Privacy check: NO lobby payload ever contains email or password
    const allBroadcasts = JSON.stringify({
      poses: publishPose.mock.calls,
      horns: publishHorn.mock.calls,
      celebrates: publishCelebrate.mock.calls,
    });
    expect(allBroadcasts).not.toContain(secretEmail);
    expect(allBroadcasts).not.toContain(secretPass);
    expect(publishCelebrate).toHaveBeenCalledWith(0);

    unmount();
    expect(destroy).toHaveBeenCalledTimes(1);
  });

  it("collides with live remote cars and emits bump impulses without blocking exiting cars", () => {
    let capturedCallbacks: LoginLobbyCallbacks | null = null;
    const publishBump = vi.fn();

    const fakeLobbyFactory = (
      _client: unknown,
      callbacks: LoginLobbyCallbacks,
    ): LoginLobby => {
      capturedCallbacks = callbacks;
      return {
        id: "yellow-local",
        publishPose: vi.fn(),
        publishHorn: vi.fn(),
        publishCelebrate: vi.fn(),
        publishBump,
        destroy: vi.fn(),
      };
    };

    render(
      <AdminLoginPage
        signIn={vi.fn().mockResolvedValue(true)}
        onSuccess={vi.fn()}
        lobbyFactory={fakeLobbyFactory}
      />,
    );

    // Place Red car directly ahead of Yellow's spawn (600, 640)
    act(() => {
      capturedCallbacks?.onRemotePose({
        id: "red-peer",
        slot: 1,
        x: 600,
        y: 550,
        a: Math.PI / 2,
        vx: 0,
        vy: 0,
        exiting: false,
      });
    });

    fireEvent.keyDown(window, { code: "ArrowUp" });
    stepFrames(40);
    fireEvent.keyUp(window, { code: "ArrowUp" });

    expect(publishBump).toHaveBeenCalled();
    const [slot, targetId, ivx, ivy] = publishBump.mock.calls[0];
    expect(slot).toBe(0);
    expect(targetId).toBe("red-peer");
    expect(typeof ivx).toBe("number");
    expect(typeof ivy).toBe("number");
    expect(ivy).toBeLessThan(0); // Pushes Red upward (away from Yellow)

    // Receiving a bump impulse while idle in the lot executes safely
    act(() => {
      capturedCallbacks?.onRemoteBump?.({
        id: "red-peer",
        slot: 1,
        targetId: "yellow-local",
        ivx: 120,
        ivy: 0,
      });
    });
    stepFrames(5);
  });

  it("collects 5 boosters to unlock boost and respawns all 5 if wasted", () => {
    const { container } = render(
      <AdminLoginPage signIn={vi.fn().mockResolvedValue(true)} onSuccess={vi.fn()} />,
    );
    const canvas = container.querySelector("canvas")!;
    vi.spyOn(canvas, "getBoundingClientRect").mockReturnValue({
      left: 0,
      top: 0,
      width: 1200,
      height: 750,
      right: 1200,
      bottom: 750,
      x: 0,
      y: 0,
      toJSON: () => ({}),
    });

    const driveTo = (x: number, y: number, frames = 90) => {
      pointerDownAt(canvas, x, y);
      stepFrames(frames);
    };

    // Lobby displays 10 total boosters while only 5 are required to unlock boost
    expect(BOOSTER_POSITIONS).toHaveLength(10);
    expect(BOOSTER_COUNT).toBe(5);

    expect(screen.getByRole("button", { name: /Boost locked/i })).toBeDisabled();
    expect(screen.getByRole("button", { name: /Boost locked/i })).toHaveTextContent(
      `Boost 0/${BOOSTER_COUNT}`,
    );

    // Collect 4 of the 10 boosters (pick indices well apart to avoid accidental extra pickups)
    for (const idx of [0, 1, 2, 3]) {
      const [bx, by] = BOOSTER_POSITIONS[idx];
      driveTo(bx, by, 140);
    }
    expect(screen.getByRole("button", { name: /Boost locked/i })).toHaveTextContent(
      "Boost 4/5",
    );

    // Collect 5th booster -> Boost unlocked!
    const [lastX, lastY] = BOOSTER_POSITIONS[5];
    driveTo(lastX, lastY, 140);
    const boostBtn = screen.getByRole("button", { name: "Boost (Shift)" });
    expect(boostBtn).toBeEnabled();
    expect(screen.getByRole("status")).toHaveTextContent("BOOST READY!");

    // Trigger boost via Shift while pointing away from the gate -> drain full fuel
    fireEvent.keyDown(window, { code: "ShiftLeft" });
    expect(screen.getByRole("button", { name: "Boosting" })).toBeDisabled();
    stepFrames(Math.ceil((BOOST_DURATION_SEC * 1000) / 20) + 15);
    fireEvent.keyUp(window, { code: "ShiftLeft" });

    expect(screen.getByRole("status")).toHaveTextContent("Boost wasted!");
    expect(screen.getByRole("button", { name: /Boost locked/i })).toHaveTextContent(
      "Boost 0/5",
    );

    // Boosters respawned at their original positions and can be collected again
    const [firstX, firstY] = BOOSTER_POSITIONS[0];
    driveTo(firstX, firstY, 140);
    expect(screen.getByRole("button", { name: /Boost locked/i }).textContent).toMatch(
      /^Boost [1-4]\/5$/,
    );
  });

  it("smashes the gate with boost, broadcasts 60s break, and enters via shortcut", async () => {
    vi.stubEnv("VITE_DEMO_ADMIN_EMAIL", "admin@demo.local");
    vi.stubEnv("VITE_DEMO_ADMIN_PASSWORD", "DemoPass@123");

    let capturedCallbacks: LoginLobbyCallbacks | null = null;
    const publishGateBreak = vi.fn();
    const fakeLobbyFactory = (
      _client: unknown,
      callbacks: LoginLobbyCallbacks,
    ): LoginLobby => {
      capturedCallbacks = callbacks;
      return {
        id: "yellow-local",
        publishPose: vi.fn(),
        publishHorn: vi.fn(),
        publishCelebrate: vi.fn(),
        publishGateBreak,
        destroy: vi.fn(),
      };
    };

    const signIn = vi.fn().mockResolvedValue(true);
    const onSuccess = vi.fn();
    const { container } = render(
      <AdminLoginPage
        signIn={signIn}
        onSuccess={onSuccess}
        lobbyFactory={fakeLobbyFactory}
      />,
    );
    const canvas = container.querySelector("canvas")!;
    vi.spyOn(canvas, "getBoundingClientRect").mockReturnValue({
      left: 0,
      top: 0,
      width: 1200,
      height: 750,
      right: 1200,
      bottom: 750,
      x: 0,
      y: 0,
      toJSON: () => ({}),
    });

    const driveTo = (x: number, y: number, frames = 140) => {
      pointerDownAt(canvas, x, y);
      stepFrames(frames);
    };

    // Collect 5 of the 10 boosters, then line up below the gate facing straight up
    driveTo(BOOSTER_POSITIONS[0][0], BOOSTER_POSITIONS[0][1]);
    driveTo(BOOSTER_POSITIONS[1][0], BOOSTER_POSITIONS[1][1]);
    driveTo(BOOSTER_POSITIONS[4][0], BOOSTER_POSITIONS[4][1]);
    driveTo(BOOSTER_POSITIONS[5][0], BOOSTER_POSITIONS[5][1]);
    driveTo(BOOSTER_POSITIONS[6][0], BOOSTER_POSITIONS[6][1]);
    driveTo(600, 460);
    driveTo(600, 355, 80);

    expect(screen.getByRole("button", { name: "Boost (Shift)" })).toBeEnabled();

    // Activate boost via the on-screen button and smash into the gate!
    const beforeSmash = Date.now();
    fireEvent.click(screen.getByRole("button", { name: "Boost (Shift)" }));
    stepFrames(25);

    expect(publishGateBreak).toHaveBeenCalledTimes(1);
    expect(publishGateBreak.mock.calls[0][0]).toBe(0);
    expect(publishGateBreak.mock.calls[0][1]).toBe(
      beforeSmash + GATE_BROKEN_DURATION_MS,
    );
    expect(screen.getByTestId("gate-broken-timer")).toHaveAttribute(
      "aria-label",
      "Gate broken countdown: 60 seconds",
    );
    expect(screen.getByRole("status")).toHaveTextContent("GATE SMASHED!");
    expect(capturedCallbacks).not.toBeNull();

    // Wait past smash-recoil grace period (700ms) and drive straight through broken gate
    act(() => {
      vi.advanceTimersByTime(800);
    });
    stepFrames(45);
    fireEvent.keyDown(window, { code: "ArrowUp" });
    stepFrames(50);
    fireEvent.keyUp(window, { code: "ArrowUp" });
    await flushMicrotasks();

    expect(signIn).toHaveBeenCalledWith("admin@demo.local", "DemoPass@123");
    stepFrames(120);
    act(() => {
      vi.advanceTimersByTime(1000);
    });
    expect(onSuccess).toHaveBeenCalledTimes(1);
    vi.unstubAllEnvs();
  });

  it("syncs remote gate break countdown, shares it with late joiners, allows entry, and relocks at 60s", async () => {
    vi.stubEnv("VITE_DEMO_ADMIN_EMAIL", "admin@demo.local");
    vi.stubEnv("VITE_DEMO_ADMIN_PASSWORD", "DemoPass@123");

    let capturedCallbacks: LoginLobbyCallbacks | null = null;
    const publishGateBreak = vi.fn();
    const fakeLobbyFactory = (
      _client: unknown,
      callbacks: LoginLobbyCallbacks,
    ): LoginLobby => {
      capturedCallbacks = callbacks;
      return {
        id: "yellow-local",
        publishPose: vi.fn(),
        publishHorn: vi.fn(),
        publishCelebrate: vi.fn(),
        publishGateBreak,
        destroy: vi.fn(),
      };
    };

    const signIn = vi.fn().mockResolvedValue(true);
    const { container } = render(
      <AdminLoginPage
        signIn={signIn}
        onSuccess={vi.fn()}
        lobbyFactory={fakeLobbyFactory}
      />,
    );

    const brokenAt = Date.now();
    const brokenUntil = brokenAt + GATE_BROKEN_DURATION_MS;
    act(() => {
      capturedCallbacks?.onRemoteGateBreak?.({
        id: "red-peer",
        slot: 1,
        brokenAt,
        brokenUntil,
      });
    });
    stepFrames(2);

    expect(screen.getByTestId("gate-broken-timer")).toHaveAttribute(
      "aria-label",
      "Gate broken countdown: 60 seconds",
    );
    expect(screen.getByRole("status")).toHaveTextContent(
      "Red car smashed the gate!",
    );

    // Advance 30s -> countdown updates to 30s for everyone
    act(() => {
      vi.advanceTimersByTime(30_000);
    });
    stepFrames(2);
    expect(screen.getByTestId("gate-broken-timer")).toHaveAttribute(
      "aria-label",
      "Gate broken countdown: 30 seconds",
    );

    // Late joiner arrives -> active break is re-broadcast with original brokenUntil
    act(() => {
      capturedCallbacks?.onMembersChange([
        { id: "yellow-local", slot: 0, joinedAt: 1 },
        { id: "teal-late", slot: 2, joinedAt: 2 },
      ]);
    });
    expect(publishGateBreak).toHaveBeenCalledWith(1, brokenUntil);

    // Advance past 60s -> gate re-locks cleanly and timer hides
    act(() => {
      vi.advanceTimersByTime(31_000);
    });
    stepFrames(2);
    expect(screen.queryByTestId("gate-broken-timer")).toBeNull();
    expect(screen.getByRole("status")).toHaveTextContent("Gate re-locked!");

    // Re-open via another remote break and confirm local user can drive straight in without collecting boosters
    const secondBreakUntil = Date.now() + GATE_BROKEN_DURATION_MS;
    act(() => {
      capturedCallbacks?.onRemoteGateBreak?.({
        id: "blue-peer",
        slot: 3,
        brokenAt: Date.now(),
        brokenUntil: secondBreakUntil,
      });
    });
    const canvas = container.querySelector("canvas")!;
    vi.spyOn(canvas, "getBoundingClientRect").mockReturnValue({
      left: 0,
      top: 0,
      width: 1200,
      height: 750,
      right: 1200,
      bottom: 750,
      x: 0,
      y: 0,
      toJSON: () => ({}),
    });
    pointerDownAt(canvas, 600, 260);
    stepFrames(140);
    await flushMicrotasks();

    expect(signIn).toHaveBeenCalledWith("admin@demo.local", "DemoPass@123");
    vi.unstubAllEnvs();
  });

  it("draws app logo inside boosters, removes top-left badge and center text, and dismisses instructions", () => {
    const fillTextSpy = vi.fn();
    const drawImageSpy = vi.fn();
    vi.stubGlobal(
      "Image",
      class MockImage {
        src = "";
        complete = true;
        naturalWidth = 512;
      },
    );
    vi.spyOn(HTMLCanvasElement.prototype, "getContext").mockImplementation(
      () =>
        ({
          ...createMockCanvasContext(),
          fillText: fillTextSpy,
          drawImage: drawImageSpy,
        }) as unknown as CanvasRenderingContext2D,
    );

    render(<AdminLoginPage signIn={vi.fn()} onSuccess={vi.fn()} />);
    drawImageSpy.mockClear();
    stepFrames(1);

    // Separate top-left logo badge is removed
    expect(screen.queryByLabelText("STHAVYA Admin")).toBeNull();
    expect(screen.queryByAltText("STHAVYA")).toBeNull();

    // App logo is drawn on all 10 boosters + 1 HUD pill on a single frame
    const logoDraws = drawImageSpy.mock.calls.filter(
      (call) => (call[0] as { src?: string })?.src === "/Sthavya_Logo_Transparent.png",
    );
    expect(logoDraws.length).toBe(11);

    const drawnTexts = fillTextSpy.mock.calls.map((c) => String(c[0]));
    expect(drawnTexts).not.toContain("STHAVYA ADMIN");
    expect(drawnTexts).not.toContain(
      "Park your details. Drive into the gate to sign in.",
    );
    expect(drawnTexts.some((t) => t.includes("or WASD drive"))).toBe(false);
    // Live player count pill (e.g. "1/10 live", "2/5 live") is hidden
    expect(drawnTexts.some((t) => t.includes("live"))).toBe(false);

    const howToPlay = screen.getByTestId("how-to-play-card");
    expect(howToPlay).toBeVisible();
    fireEvent.click(screen.getByRole("button", { name: "Close how to play" }));
    expect(screen.queryByTestId("how-to-play-card")).toBeNull();
  });

  it("renders only live users' cars and never draws unoccupied placeholder cars", () => {
    const translateSpy = vi.fn();
    vi.spyOn(HTMLCanvasElement.prototype, "getContext").mockImplementation(
      () =>
        ({
          ...createMockCanvasContext(),
          translate: translateSpy,
        }) as unknown as CanvasRenderingContext2D,
    );

    render(<AdminLoginPage signIn={vi.fn()} onSuccess={vi.fn()} />);
    translateSpy.mockClear();
    stepFrames(1);

    // Unoccupied placeholder spawn coordinates (Red 220,660, Teal 100,660, Blue 980,660, White 1100,660) are NOT drawn
    const translatedPoints = translateSpy.mock.calls.map(
      ([x, y]) => `${x},${y}`,
    );
    expect(translatedPoints).not.toContain("220,660");
    expect(translatedPoints).not.toContain("100,660");
    expect(translatedPoints).not.toContain("980,660");
    expect(translatedPoints).not.toContain("1100,660");
    // Only the local user's car (Yellow at 600,640) is drawn
    expect(translatedPoints).toContain("600,640");
  });

  it("persists broken gate and remaining timer across browser refresh while resetting car to spawn", () => {
    const store = new Map<string, string>();
    vi.stubGlobal("localStorage", {
      getItem: (k: string) => store.get(k) ?? null,
      setItem: (k: string, v: string) => {
        store.set(k, v);
      },
      removeItem: (k: string) => {
        store.delete(k);
      },
      clear: () => {
        store.clear();
      },
    });

    let capturedCallbacks: LoginLobbyCallbacks | null = null;
    const publishGateBreak = vi.fn();
    const fakeLobbyFactory = (
      _client: unknown,
      callbacks: LoginLobbyCallbacks,
    ): LoginLobby => {
      capturedCallbacks = callbacks;
      return {
        id: "tab-1",
        publishPose: vi.fn(),
        publishHorn: vi.fn(),
        publishCelebrate: vi.fn(),
        publishGateBreak,
        destroy: vi.fn(),
      };
    };

    const { unmount } = render(
      <AdminLoginPage
        signIn={vi.fn()}
        onSuccess={vi.fn()}
        lobbyFactory={fakeLobbyFactory}
      />,
    );

    const brokenAt = Date.now();
    const brokenUntil = brokenAt + GATE_BROKEN_DURATION_MS;
    act(() => {
      capturedCallbacks?.onRemoteGateBreak?.({
        id: "red-peer",
        slot: 1,
        brokenAt,
        brokenUntil,
      });
    });
    stepFrames(2);
    expect(screen.getByTestId("gate-broken-timer")).toHaveAttribute(
      "aria-label",
      "Gate broken countdown: 60 seconds",
    );

    // Simulate user refreshing the browser 20 seconds later
    unmount();
    act(() => {
      vi.advanceTimersByTime(20_000);
    });

    const translateSpy = vi.fn();
    vi.spyOn(HTMLCanvasElement.prototype, "getContext").mockImplementation(
      () =>
        ({
          ...createMockCanvasContext(),
          translate: translateSpy,
        }) as unknown as CanvasRenderingContext2D,
    );

    const publishGateBreakAfterRefresh = vi.fn();
    let callbacksAfterRefresh: LoginLobbyCallbacks | null = null;
    render(
      <AdminLoginPage
        signIn={vi.fn()}
        onSuccess={vi.fn()}
        lobbyFactory={(_client, callbacks) => {
          callbacksAfterRefresh = callbacks;
          return {
            id: "tab-1-reloaded",
            publishPose: vi.fn(),
            publishHorn: vi.fn(),
            publishCelebrate: vi.fn(),
            publishGateBreak: publishGateBreakAfterRefresh,
            destroy: vi.fn(),
          };
        }}
      />,
    );
    translateSpy.mockClear();
    stepFrames(2);

    // Timer continues at 40s (NOT reset to 60s), car resets to spawn (600,640)
    expect(screen.getByTestId("gate-broken-timer")).toHaveAttribute(
      "aria-label",
      "Gate broken countdown: 40 seconds",
    );
    expect(
      translateSpy.mock.calls.map(([x, y]) => `${x},${y}`),
    ).toContain("600,640");

    // Re-broadcasts remaining brokenUntil to newly joining peers
    act(() => {
      callbacksAfterRefresh?.onMembersChange([
        { id: "tab-1-reloaded", slot: 0, joinedAt: 1 },
        { id: "late-peer", slot: 2, joinedAt: 2 },
      ]);
    });
    expect(publishGateBreakAfterRefresh).toHaveBeenCalledWith(1, brokenUntil);

    // Clears storage cleanly when timer expires
    act(() => {
      vi.advanceTimersByTime(41_000);
    });
    stepFrames(2);
    expect(screen.queryByTestId("gate-broken-timer")).toBeNull();
    expect(window.localStorage.getItem(GATE_BREAK_STORAGE_KEY)).toBeNull();
  });

  it("hides manual login bays behind the disguised floor hatch and toggles them", () => {
    render(<AdminLoginPage signIn={vi.fn()} onSuccess={vi.fn()} />);

    const hatch = screen.getByRole("button", { name: "Toggle floor hatch" });
    expect(hatch).toHaveAttribute("aria-expanded", "false");
    expect(screen.queryByRole("button", { name: "Auto-park ⏎" })).toBeNull();
    expect(screen.getByLabelText("Email")).not.toBeVisible();
    expect(screen.getByLabelText("Password")).not.toBeVisible();

    // First click opens the hatch and reveals both manual bays + Auto-park
    fireEvent.click(hatch);
    expect(hatch).toHaveAttribute("aria-expanded", "true");
    expect(screen.getByRole("button", { name: "Auto-park ⏎" })).toBeVisible();
    expect(screen.getByLabelText("Email")).toBeVisible();
    expect(screen.getByLabelText("Password")).toBeVisible();

    // Second click closes the hatch and hides them again
    fireEvent.click(hatch);
    expect(hatch).toHaveAttribute("aria-expanded", "false");
    expect(screen.queryByRole("button", { name: "Auto-park ⏎" })).toBeNull();
    expect(screen.getByLabelText("Email")).not.toBeVisible();
    expect(screen.getByLabelText("Password")).not.toBeVisible();
  });
});
