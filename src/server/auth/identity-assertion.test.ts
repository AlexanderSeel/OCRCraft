import { describe, expect, it } from "vitest";
import { createBrowserSession, SESSION_SECONDS, signActorAssertion, verifyActorAssertion, verifyBrowserSession } from "./identity-assertion";

describe("signed actor assertions", () => {
  const secret = "test-only-identity-secret";
  const issuedAt = 1_700_000_000;

  it("accepts a fresh assertion and normalizes the email", () => {
    const signature = signActorAssertion("Trainer@Example.org", issuedAt, secret);
    expect(verifyActorAssertion(`trainer@example.org|${issuedAt}|${signature}`, secret, issuedAt + 60)).toEqual({
      email: "trainer@example.org",
      issuedAt,
    });
  });

  it("accepts a browser session beyond five minutes, independently of proxy assertions", () => {
    const email = "trainer@example.org";
    const session = createBrowserSession(email, issuedAt);
    expect(verifyBrowserSession(session, issuedAt + 301)).toEqual({ email, issuedAt });
    expect(verifyBrowserSession(session, issuedAt + SESSION_SECONDS + 1)).toBeNull();
    expect(verifyActorAssertion(session, secret, issuedAt + 1)).toBeNull();
    const proxy = [email, issuedAt, signActorAssertion(email, issuedAt, secret)].join("|");
    expect(verifyBrowserSession(proxy, issuedAt + 1)).toBeNull();
  });

  it("rejects tampering, stale assertions and future timestamps", () => {
    const signature = signActorAssertion("trainer@example.org", issuedAt, secret);
    expect(verifyActorAssertion(`admin@example.org|${issuedAt}|${signature}`, secret, issuedAt + 60)).toBeNull();
    expect(verifyActorAssertion(`trainer@example.org|${issuedAt}|${signature}`, secret, issuedAt + 301)).toBeNull();
    expect(verifyActorAssertion(`trainer@example.org|${issuedAt + 1}|${signature}`, secret, issuedAt)).toBeNull();
  });
});
