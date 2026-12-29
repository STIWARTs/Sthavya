import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import { createDemoAdminApi } from "./api";
import { App } from "./App";
import { BayPlan, evaluateVehicleFit } from "./components/BayPlan";
import { ReviewQueuePage } from "./components/ReviewQueuePage";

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

    await waitFor(() => {
      expect(onNotify).toHaveBeenCalledWith("Listing approved");
    });

    await user.type(reasonInput, "Operational review");
    await user.click(screen.getByRole("button", { name: "Suspend listing" }));

    const dialog = await screen.findByRole("dialog");
    await user.click(
      within(dialog).getByRole("button", { name: "Suspend listing" }),
    );

    await waitFor(() => {
      expect(onNotify).toHaveBeenCalledWith("Listing suspended");
    });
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
  it("evaluates 5.0m x 2.5m bay as fitting hatchback and sedan but not SUV", () => {
    expect(evaluateVehicleFit("HATCHBACK", 5.0, 2.5)).toBe("Fits");
    expect(evaluateVehicleFit("SEDAN", 5.0, 2.5)).toBe("Fits");
    expect(evaluateVehicleFit("SUV", 5.0, 2.5)).toBe("Tight or too big");

    render(
      <BayPlan
        lengthM={5.0}
        widthM={2.5}
        vehicleTypes={["HATCHBACK", "SEDAN", "SUV"]}
      />,
    );
    expect(screen.getAllByText("Fits")).toHaveLength(2);
    expect(screen.getByText("Tight or too big")).toBeInTheDocument();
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
});
