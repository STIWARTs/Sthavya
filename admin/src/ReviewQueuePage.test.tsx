import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { createDemoAdminApi } from "./api";
import { App } from "./App";
import { BayPlan, evaluateVehicleFit } from "./components/BayPlan";
import { ReviewQueuePage } from "./components/ReviewQueuePage";

beforeEach(() => {
  window.history.replaceState(null, "", "/");
});

describe("ReviewQueuePage", () => {
  it("loads pending DEMO listing and requires a reason before rejecting", async () => {
    const user = userEvent.setup();
    render(<ReviewQueuePage api={createDemoAdminApi()} />);

    expect(
      await screen.findByRole("heading", {
        name: "DEMO Covered Bay — Civil Lines",
      }),
    ).toBeInTheDocument();

    await user.click(
      within(screen.getByRole("complementary")).getByRole("button", {
        name: "Reject listing",
      }),
    );
    expect(
      await screen.findByText("Enter a review reason before rejecting."),
    ).toBeInTheDocument();
  });

  it("gates document acceptance until viewed and gates approval on checklist", async () => {
    const user = userEvent.setup();
    const onNotify = vi.fn();
    render(<ReviewQueuePage api={createDemoAdminApi()} onNotify={onNotify} />);

    await screen.findByRole("heading", {
      name: "DEMO Covered Bay — Civil Lines",
    });

    const acceptDocBtn = screen.getByRole("button", { name: "Accept" });
    expect(acceptDocBtn).toBeDisabled();

    await user.click(screen.getByRole("button", { name: "View document" }));
    await user.click(screen.getByRole("button", { name: "Close" }));
    expect(acceptDocBtn).toBeEnabled();

    const approveBtn = screen.getByRole("button", { name: "Approve listing" });
    expect(approveBtn).toBeDisabled();

    const checkboxes = screen.getAllByRole("checkbox");
    expect(checkboxes).toHaveLength(5);
    for (const box of checkboxes) {
      await user.click(box);
    }
    expect(approveBtn).toBeEnabled();

    const reasonInput = screen.getByLabelText("Reason (required)");
    await user.type(reasonInput, "Submission complete and DEMO compliant");
    await user.click(approveBtn);

    const dialog = await screen.findByRole("dialog");
    await user.click(
      within(dialog).getByRole("button", { name: "Confirm approval" }),
    );

    await waitFor(() => {
      expect(onNotify).toHaveBeenCalledWith("Listing approved");
    });

    await user.click(screen.getByRole("tab", { name: /Approved/i }));
    expect(screen.getByText("Approved & live")).toBeInTheDocument();
    expect(
      screen.queryByRole("button", { name: "Reject listing" }),
    ).not.toBeInTheDocument();
    expect(
      screen.queryByRole("button", { name: "Suspend listing" }),
    ).not.toBeInTheDocument();
    expect(screen.queryByLabelText("Reason (required)")).not.toBeInTheDocument();
  });

  it("rejects a pending listing after confirm dialog", async () => {
    const user = userEvent.setup();
    const onNotify = vi.fn();
    render(<ReviewQueuePage api={createDemoAdminApi()} onNotify={onNotify} />);

    await screen.findByRole("heading", {
      name: "DEMO Covered Bay — Civil Lines",
    });
    await user.type(
      screen.getByLabelText("Reason (required)"),
      "Photo is unclear",
    );
    await user.click(
      within(screen.getByRole("complementary")).getByRole("button", {
        name: "Reject listing",
      }),
    );

    const dialog = await screen.findByRole("dialog");
    await user.click(
      within(dialog).getByRole("button", { name: "Reject listing" }),
    );

    await waitFor(() => {
      expect(onNotify).toHaveBeenCalledWith("Listing rejected");
    });
  });
});

describe("BayPlan vehicle fit", () => {
  it("evaluates 5.0m x 2.5m bay using §11 dimensions and verdicts", () => {
    expect(evaluateVehicleFit("HATCHBACK", 5.0, 2.5)).toBe("Fits");
    expect(evaluateVehicleFit("SEDAN", 5.0, 2.5)).toBe("Fits");
    expect(evaluateVehicleFit("SUV", 5.0, 2.5)).toBe("Tight");
    expect(evaluateVehicleFit("SUV", 4.0, 1.8)).toBe("Does not fit");
    expect(evaluateVehicleFit("UNKNOWN", 5.0, 2.5)).toBe("Not enough data");

    render(
      <BayPlan
        lengthM={5.0}
        widthM={2.5}
        vehicleTypes={["HATCHBACK", "SEDAN", "SUV"]}
      />,
    );
    expect(screen.getAllByText("Fits")).toHaveLength(2);
    expect(screen.getByText("Tight")).toBeInTheDocument();
  });
});

describe("App shell consistency", () => {
  it("uses the same data source across Overview, Bookings, and Review queue", async () => {
    const user = userEvent.setup();
    render(<App api={createDemoAdminApi()} />);

    const metrics = await screen.findByLabelText("Key counts");
    expect(within(metrics).getByText("Pending review")).toBeInTheDocument();
    expect(within(metrics).getByText("Bookings")).toBeInTheDocument();

    await user.click(screen.getByRole("button", { name: "Bookings" }));
    expect(
      await screen.findByRole("heading", { name: "Bookings" }),
    ).toBeInTheDocument();
    expect(screen.getByText("BK-BBFF20E3")).toBeInTheDocument();
  });

  it("renders the mobile app download row and sidebar theme picker with all 8 choices", async () => {
    const user = userEvent.setup();
    render(<App api={createDemoAdminApi()} />);

    const downloadLink = await screen.findByRole("link", {
      name: "Get the Android app",
    });
    expect(downloadLink).toHaveAttribute(
      "href",
      "https://github.com/STIWARTs/Sthavya/releases/latest",
    );
    expect(downloadLink).toHaveAttribute("target", "_blank");
    expect(downloadLink).toHaveAttribute("rel", "noopener noreferrer");

    await user.click(screen.getByRole("button", { name: /Theme: Gateway/i }));
    const radios = screen.getAllByRole("radio");
    expect(radios).toHaveLength(8);
    expect(document.documentElement.dataset.theme).toBe("gateway");
    expect(document.documentElement.classList.contains("dark")).toBe(false);
    await user.click(screen.getByRole("radio", { name: "Petrol" }));
    expect(document.documentElement.dataset.theme).toBe("petrol");
    expect(document.documentElement.classList.contains("dark")).toBe(false);
    await user.click(screen.getByRole("radio", { name: "Midnight" }));
    expect(document.documentElement.dataset.theme).toBe("midnight");
    expect(document.documentElement.classList.contains("dark")).toBe(true);
    // Reset back to default gateway for clean test state
    await user.click(screen.getByRole("radio", { name: "Gateway" }));

    await user.click(screen.getByRole("button", { name: "Collapse sidebar" }));
    const compactLink = screen.getByRole("link", {
      name: "Get the Android app",
    });
    expect(compactLink).toHaveAttribute(
      "href",
      "https://github.com/STIWARTs/Sthavya/releases/latest",
    );
  });
});
