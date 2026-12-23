import { defineConfig, devices } from "@playwright/test";
import path from "node:path";
import { randomBytes } from "node:crypto";

// Use a disposable session key for the fixture and its local Next server.
process.env.OCRCRAFT_SESSION_SECRET = process.env.OCRCRAFT_E2E_SESSION_SECRET ?? randomBytes(32).toString("hex");
const playwrightPort = process.env.PLAYWRIGHT_PORT ?? "3001";
const playwrightBaseUrl = process.env.PLAYWRIGHT_BASE_URL ?? `http://127.0.0.1:${playwrightPort}`;
const playwrightDatabasePath = process.env.OCRCRAFT_E2E_DB_PATH ?? path.join(process.cwd(), "e2e", ".auth", "ocrcraft-e2e.duckdb");

export default defineConfig({
  testDir: "./e2e",
  globalSetup: "./e2e/global-setup.ts",
  timeout: 90_000,
  expect: {
    timeout: 15_000,
  },
  fullyParallel: false,
  forbidOnly: Boolean(process.env.CI),
  retries: process.env.CI ? 1 : 0,
  // All workers share one file-backed DuckDB database. A single worker keeps
  // browser tests deterministic and avoids Windows lock starvation while the
  // application-level lock still protects concurrent server requests.
  workers: 1,
  reporter: process.env.CI ? "line" : "list",
  use: {
    baseURL: playwrightBaseUrl,
    navigationTimeout: 75_000,
    trace: "retain-on-failure",
    storageState: "e2e/.auth/storage-state.json",
  },
  webServer: {
    command: `npm run start -- --hostname 127.0.0.1 --port ${playwrightPort}`,
    // The health check runs before globalSetup replaces the database. A page
    // request here caches the previous file's migration state in the server.
    url: new URL("/brand/ocr-training-header.webp", playwrightBaseUrl).href,
    env: {
      OCRCRAFT_DB_PATH: playwrightDatabasePath,
      OCRCRAFT_LOGIN_CODE: process.env.OCRCRAFT_LOGIN_CODE ?? "",
      OCRCRAFT_ACTOR_EMAIL: "",
      OCRCRAFT_SESSION_SECRET: process.env.OCRCRAFT_SESSION_SECRET,
      OCRCRAFT_AUTO_IMPORT_EXTERNAL_EXERCISES: "false",
    },
    reuseExistingServer: process.env.PLAYWRIGHT_REUSE_SERVER === "1",
    timeout: 120_000,
  },
  projects: [
    {
      name: "chromium",
      use: { ...devices["Desktop Chrome"] },
    },
  ],
});
