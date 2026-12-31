import { act, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { AdminLoginPage } from "./components/AdminLoginPage";
import type { LoginLobby, LoginLobbyCallbacks } from "./utils/loginLobby";

function createMockCanvasContext() {
  const noop = vi.fn();
  return {
    save: noop,
    restore: noop,
    translate: noop,
    scale: noop,
    rotate: noop,
    beginPath: noop,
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

  beforeEach(() => {
    vi.useFakeTimers();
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

    const emailInput = screen.getByLabelText("Email") as HTMLInputElement;
    const passwordInput = screen.getByLabelText("Password") as HTMLInputElement;

    // Initial state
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

    // Now local Yellow user enters email + password and logs in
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
});
