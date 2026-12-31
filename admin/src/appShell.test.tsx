import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import { AppShell } from "./components/shell/AppShell";

describe("AppShell Layout C (topbar)", () => {
  it("renders top bar tabs, More menu with overflow items, and keeps data-layout='topbar'", async () => {
    const user = userEvent.setup();
    const onNavigate = vi.fn();

    const { container } = render(
      <AppShell
        layout="topbar"
        active="overview"
        onNavigate={onNavigate}
        pendingCount={2}
        openReportsCount={1}
        onOpenPending={vi.fn()}
        onOpenReports={vi.fn()}
        onOpenSearch={vi.fn()}
        themeChoice="gateway"
        onThemeChange={vi.fn()}
        isLive={false}
      >
        <div>Page body</div>
      </AppShell>,
    );

    expect(container.querySelector('[data-layout="topbar"]')).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Overview" })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: /Review queue/i })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Bookings" })).toBeInTheDocument();

    await user.click(screen.getByRole("button", { name: /More/i }));
    expect(screen.getByRole("menuitem", { name: "Owners" })).toBeInTheDocument();
    expect(screen.getByRole("menuitem", { name: "Activity" })).toBeInTheDocument();
    expect(
      screen.getByRole("menuitem", { name: "Get the Android app" }),
    ).toBeInTheDocument();
  });
});
