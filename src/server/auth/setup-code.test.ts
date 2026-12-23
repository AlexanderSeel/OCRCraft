import { afterEach, describe, expect, it, vi } from "vitest";
import { checkSetupCode, needsSetupCode } from "./setup-code";

describe("first administrator setup", () => {
  afterEach(() => vi.unstubAllEnvs());

  it("requires the private setup code on the Launchbay volume", () => {
    vi.stubEnv("OCRCRAFT_DB_PATH", "/app/state/ocrcraft.duckdb");
    vi.stubEnv("OCRCRAFT_SETUP_CODE", "");
    expect(needsSetupCode()).toBe(true);
    expect(() => checkSetupCode("")).toThrow();
    expect(() => checkSetupCode("guess")).toThrow();
  });

  it("allows an operator override without changing unrelated local installs", () => {
    vi.stubEnv("OCRCRAFT_DB_PATH", "local.duckdb");
    vi.stubEnv("OCRCRAFT_SETUP_CODE", undefined);
    expect(needsSetupCode()).toBe(false);
    checkSetupCode("");
    vi.stubEnv("OCRCRAFT_SETUP_CODE", "test-deployment-code");
    expect(needsSetupCode()).toBe(true);
    expect(() => checkSetupCode("other")).toThrow();
    checkSetupCode("test-deployment-code");
    vi.stubEnv("OCRCRAFT_DB_PATH", "/app/state/ocrcraft.duckdb");
    checkSetupCode("test-deployment-code");
  });
});
