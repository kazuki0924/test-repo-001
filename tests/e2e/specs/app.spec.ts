import { expect, test } from "@playwright/test";

test.describe("Backend API - Health", () => {
  test("GET /api/health returns healthy status", async ({ request }) => {
    const response = await request.get("/api/health");

    expect(response.status()).toBe(200);
    expect(response.headers()["content-type"]).toContain("application/json");

    const body = await response.json();
    expect(body).toEqual({ status: "api is healthy" });
  });

  test("OPTIONS /api/health returns CORS headers", async ({ request }) => {
    const response = await request.fetch("/api/health", { method: "OPTIONS" });

    expect(response.status()).toBe(204);
    expect(response.headers()["access-control-allow-origin"]).toBe("*");
    expect(response.headers()["access-control-allow-methods"]).toContain("GET");
  });
});

test.describe("Frontend React SPA", () => {
  test("renders page title", async ({ page }) => {
    await page.goto("/");

    await expect(page.locator("h1")).toHaveText("Example React SPA");
  });

  test("displays API health status from backend", async ({ page }) => {
    await page.goto("/");

    // Wait for the loading state to resolve
    await expect(page.locator(".status")).toBeVisible({ timeout: 10_000 });
    await expect(page.locator(".status")).toHaveText("api is healthy");
  });

  test("does not show error state when backend is reachable", async ({ page }) => {
    await page.goto("/");

    // Wait for status to appear (API responded)
    await expect(page.locator(".status")).toBeVisible({ timeout: 10_000 });

    // Error element should not exist
    await expect(page.locator(".error")).not.toBeVisible();
  });

  test("SPA routing serves index.html for unknown routes", async ({ page }) => {
    const response = await page.goto("/some/unknown/route");

    // Nginx should serve index.html (200) for SPA routes
    expect(response?.status()).toBe(200);
    await expect(page.locator("h1")).toHaveText("Example React SPA");
  });
});
