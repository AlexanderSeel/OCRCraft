import { randomUUID } from "node:crypto";
import { constants } from "node:fs";
import { copyFile, readFile, rename, stat } from "node:fs/promises";

async function fileSize(file: string) {
  try {
    return (await stat(file)).size;
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code === "ENOENT") return null;
    throw error;
  }
}

// Called under the database file lock. Only a literal Git LFS pointer may
// be moved aside. A real, damaged or unfamiliar database belongs to the user.
export async function restoreBundledDatabase(target: string, seed: string): Promise<void> {
  if (target === ":memory:") return;
  const size = await fileSize(target);
  if (size !== null) {
    if (size > 256) return;
    const content = await readFile(target, "utf8");
    if (!/^version https:\/\/git-lfs\.github\.com\/spec\/v1\r?\noid sha256:[a-f0-9]{64}\r?\nsize [0-9]+\r?\n?$/.test(content)) return;
    if (await fileSize(target + ".wal") !== null) throw new Error("DuckDB pointer has a WAL. Inspect the volume before recovery.");
  }

  const seedSize = await fileSize(seed);
  if (seedSize === null && size === null) return;
  if (!seedSize || seedSize < 4096) throw new Error("Missing or incomplete DuckDB seed. Include the actual database, not a Git LFS pointer.");
  if (size !== null) {
    await rename(target, target + ".lfs-" + randomUUID());
    console.warn("Preserved a Git LFS pointer and restoring the bundled DuckDB database.");
  }
  await copyFile(seed, target, constants.COPYFILE_EXCL);
}
