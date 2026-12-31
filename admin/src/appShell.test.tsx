import { useState } from "react";
import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import { AppShell, type AdminLayout } from "./components/shell/AppShell";

describe("AppShell Layout C (topbar)", () => {
  it("renders all top bar tabs in one line and keeps data-layout='topbar'", () => {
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
    expect(screen.getByRole("button", { name: /Reports/i })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Map" })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Owners" })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Activity" })).toBeInTheDocument();
    expect(
      screen.getByRole("link", { name: "Get the Android app" }),
    ).toBeInTheDocument();
  });

  it("switches between sidebar and topbar without unmounting page state", async () => {
    const user = userEvent.setup();

    function Harness() {
      const [layout, setLayout] = useState<AdminLayout>("sidebar");
      return (
        <AppShell
          layout={layout}
          onLayoutChange={setLayout}
          active="queue"
          onNavigate={vi.fn()}
          pendingCount={1}
          openReportsCount={0}
          onOpenPending={vi.fn()}
          onOpenReports={vi.fn()}
          onOpenSearch={vi.fn()}
          themeChoice="gateway"
          onThemeChange={vi.fn()}
          isLive={false}
        >
          <textarea aria-label="Draft note" />
        </AppShell>
      );
    }

    const { container } = render(<Harness />);
    const note = screen.getByLabelText("Draft note");
    await user.type(note, "Check authority document");

    await user.click(
      screen.getByRole("button", { name: "Operator profile menu" }),
    );
    await user.click(screen.getByRole("radio", { name: "Top bar" }));

    expect(container.querySelector('[data-layout="topbar"]')).toBeInTheDocument();
    expect(screen.getByLabelText("Draft note")).toHaveValue(
      "Check authority document",
    );
  });
});
