import { afterEach, describe, expect, it, vi } from "vitest";
import { checkSetupCode, setupCodeSource } from "./setup-code";

describe("first administrator setup", () => {
  afterEach(() => vi.unstubAllEnvs());

  it("requires the private setup code on the Launchbay volume", () => {
    vi.stubEnv("OCRCRAFT_DB_PATH", "/app/state/ocrcraft.duckdb");
    vi.stubEnv("OCRCRAFT_SETUP_CODE", "");
    expect(setupCodeSource()).toBe("launchbay");
    expect(checkSetupCode("")).toBe(false);
    expect(checkSetupCode("guess")).toBe(false);
  });

  it("allows an operator override without changing unrelated local installs", () => {
    vi.stubEnv("OCRCRAFT_DB_PATH", "local.duckdb");
    vi.stubEnv("OCRCRAFT_SETUP_CODE", undefined);
    expect(setupCodeSource()).toBeNull();
    expect(checkSetupCode("")).toBe(true);
    vi.stubEnv("OCRCRAFT_SETUP_CODE", "test-deployment-code");
    expect(setupCodeSource()).toBe("operator");
    expect(checkSetupCode("other")).toBe(false);
    expect(checkSetupCode("test-deployment-code")).toBe(true);
    vi.stubEnv("OCRCRAFT_DB_PATH", "/app/state/ocrcraft.duckdb");
    expect(checkSetupCode("test-deployment-code")).toBe(true);
  });
});
