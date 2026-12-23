import { afterEach, expect, it, vi } from "vitest";
import { validateSetup } from "./setup-validation";

const input = { setupCode: "wrong", firstName: "Ada", lastName: "Test", email: "ada@example.org",
  username: "ada", password: "example-password", clubAccessCode: "club-example" };

afterEach(() => vi.unstubAllEnvs());

it("identifies each invalid field without exposing submitted values", () => {
  vi.stubEnv("OCRCRAFT_SETUP_CODE", "private-test-value");
  expect(validateSetup(input)).toEqual({ ok: false, failure: { fields: ["setupCode"] } });
  expect(validateSetup({ ...input, username: "!", firstName: " ", email: "a@", clubAccessCode: "xx", password: "short" }))
    .toEqual({ ok: false, failure: { fields: ["setupCode", "firstName", "username", "email", "password", "clubAccessCode"] } });
});

it("checks the assigned setup code separately from the chosen club code", () => {
  vi.stubEnv("OCRCRAFT_SETUP_CODE", "private-test-value");
  expect(validateSetup({ ...input, setupCode: " private-test-value " }).ok).toBe(true);
});
