import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { expect, it } from "vitest";
import { acquireVolumeLock } from "./volume-lock";

it.runIf(process.platform === "linux")("ignores recycled PIDs and rejects a concurrent volume writer until release", async () => {
  const dir = await mkdtemp(join(tmpdir(), "ocrcraft-volume-"));
  const file = join(dir, "test.duckdb");
  try {
    await writeFile(file + ".write.lock", JSON.stringify({ pid: process.pid, createdAt: 1 }));
    const first = await acquireVolumeLock(file, 1000);
    try {
      await expect(acquireVolumeLock(file, 100)).rejects.toThrow("Timed out");
    } finally {
      await first.close();
    }
    const second = await acquireVolumeLock(file, 1000);
    await second.close();
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});
