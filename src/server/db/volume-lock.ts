import { spawn } from "node:child_process";
import { open } from "node:fs/promises";

// Podman containers can share a volume without sharing a PID namespace.
// Lock a stable inode via an inherited descriptor. The kernel releases it
// when the last descriptor closes, even if the worker is killed mid-batch.
export async function acquireVolumeLock(databasePath: string, timeoutMs: number) {
  const file = await open(databasePath + ".flock", "a+", 0o600);
  try {
    await new Promise<void>((resolve, reject) => {
      const lock = spawn("flock", ["-x", "-w", String(timeoutMs / 1000), "3"], {
        stdio: ["ignore", "ignore", "ignore", file.fd],
      });
      lock.once("error", reject);
      lock.once("exit", (code) => {
        if (code === 0) resolve();
        else reject(new Error(code === 1 ? "Timed out waiting for DuckDB volume lock" : "Cannot acquire DuckDB volume lock"));
      });
    });
    return { close: () => file.close() };
  } catch (error) {
    await file.close();
    throw error;
  }
}
