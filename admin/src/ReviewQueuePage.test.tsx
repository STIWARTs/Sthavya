import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it } from "vitest";
import { createDemoAdminApi } from "./api";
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
        name: "Reject",
      }),
    );
    expect(
      await screen.findByText(
        "Enter a review reason before approving or rejecting.",
      ),
    ).toBeInTheDocument();
  });

  it("approves a pending listing and then allows suspension with reason", async () => {
    const user = userEvent.setup();
    render(<ReviewQueuePage api={createDemoAdminApi()} />);

    await screen.findByRole("heading", {
      name: "DEMO Covered Bay — Civil Lines",
    });

    const reasonInput = screen.getByLabelText("Reason (required)");
    await user.type(reasonInput, "Submission complete and DEMO compliant");
    await user.click(screen.getByRole("button", { name: "Approve" }));

    await waitFor(() => {
      expect(
        screen.getByText("Listing approved and activated."),
      ).toBeInTheDocument();
    });

    await user.type(reasonInput, "Operational review");
    await user.click(screen.getByRole("button", { name: "Suspend listing" }));

    await waitFor(() => {
      expect(
        screen.getByText(
          "Listing suspended. Existing reservations are not cancelled automatically.",
        ),
      ).toBeInTheDocument();
    });
  });

  it("rejects a pending listing with a reason", async () => {
    const user = userEvent.setup();
    render(<ReviewQueuePage api={createDemoAdminApi()} />);

    await screen.findByRole("heading", {
      name: "DEMO Covered Bay — Civil Lines",
    });
    await user.type(
      screen.getByLabelText("Reason (required)"),
      "Photo is unclear",
    );
    await user.click(
      within(screen.getByRole("complementary")).getByRole("button", {
        name: "Reject",
      }),
    );

    await waitFor(() => {
      expect(
        screen.getByText("Listing rejected and kept inactive."),
      ).toBeInTheDocument();
    });
  });
});
