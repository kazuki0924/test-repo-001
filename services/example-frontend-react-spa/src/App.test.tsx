import { render, screen } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import App from "./App.tsx";

describe("App", () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it("shows a loading spinner initially", () => {
    vi.spyOn(global, "fetch").mockReturnValue(new Promise(() => {}));
    render(<App />);
    expect(screen.getByRole("progressbar")).toBeInTheDocument();
  });

  it("shows the API status and db data when the health check succeeds", async () => {
    vi.spyOn(global, "fetch").mockResolvedValue({
      ok: true,
      json: () =>
        Promise.resolve({
          status: "healthy",
          api: "healthy",
          db: "healthy",
          // biome-ignore lint/style/useNamingConvention: API response field name
          db_data: ["huga"],
        }),
    } as Response);

    render(<App />);
    expect(await screen.findByText("api is healthy")).toBeInTheDocument();
    expect(await screen.findByText("db data in hoge table:")).toBeInTheDocument();
    expect(await screen.findByText("huga")).toBeInTheDocument();
  });

  it("shows an error alert when the health check fails", async () => {
    vi.spyOn(global, "fetch").mockRejectedValue(new Error("network error"));

    render(<App />);
    expect(await screen.findByText("Error: could not reach API")).toBeInTheDocument();
  });

  it("shows an error alert when the response is not ok", async () => {
    vi.spyOn(global, "fetch").mockResolvedValue({
      ok: false,
    } as Response);

    render(<App />);
    expect(await screen.findByText("Error: could not reach API")).toBeInTheDocument();
  });
});
