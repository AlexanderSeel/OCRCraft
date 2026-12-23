import { createHash, timingSafeEqual } from "node:crypto";

// Launchbay sets only the volume path. Keep the random setup code outside Git.
// Operators of other instances should set their own OCRCRAFT_SETUP_CODE.
const launchbayDigest = "79730013c4f9be82abb87ef2da8da88338a979d586d5da903ac2fcdfdea18a09";

function digest(value: string) {
  return createHash("sha256").update(value).digest();
}

function expectedDigest() {
  const configured = process.env.OCRCRAFT_SETUP_CODE?.trim();
  if (configured) return digest(configured);
  if (process.env.OCRCRAFT_DB_PATH === "/app/state/ocrcraft.duckdb") {
    return Buffer.from(launchbayDigest, "hex");
  }
  return null;
}

export function setupCodeSource() {
  if (process.env.OCRCRAFT_SETUP_CODE?.trim()) return "operator";
  return expectedDigest() ? "launchbay" : null;
}

export function checkSetupCode(code: string): boolean {
  const expected = expectedDigest();
  return !expected || timingSafeEqual(expected, digest(code.trim()));
}
