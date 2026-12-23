import { mkdtemp, readFile, readdir, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { afterEach, beforeEach, describe, expect, it } from "vitest";
import { restoreBundledDatabase } from "./restore-bundled-database";

describe("DuckDB seed restoration", () => {
  const pointer = "version https://git-lfs.github.com/spec/v1\noid sha256:" + "a".repeat(64) + "\nsize 186134528\n";
  const data = Buffer.alloc(8192, 1);
  let dir: string, target: string, seed: string;

  beforeEach(async () => {
    dir = await mkdtemp(join(tmpdir(), "ocrcraft-restore-"));
    target = join(dir, "live");
    seed = join(dir, "seed");
    await writeFile(seed, data);
  });
  afterEach(async () => { await rm(dir, { recursive: true, force: true }); });

  it("installs once and leaves existing files alone", async () => {
    await restoreBundledDatabase(target, seed);
    expect(await readFile(target)).toEqual(data);
    await writeFile(target, "unknown data");
    await restoreBundledDatabase(target, seed);
    expect(await readFile(target, "utf8")).toBe("unknown data");
  });

  it("preserves an old pointer before restoring a full seed", async () => {
    await writeFile(target, pointer);
    await restoreBundledDatabase(target, seed);
    const backup = (await readdir(dir)).find(name => name.startsWith("live.lfs-"));
    expect(await readFile(join(dir, backup!), "utf8")).toBe(pointer);
    expect(await readFile(target)).toEqual(data);
  });

  it("rejects a pointer in the bundle or a conflicting WAL without changing the volume", async () => {
    await writeFile(seed, pointer);
    await expect(restoreBundledDatabase(target, seed)).rejects.toThrow("Git LFS");
    expect(await readdir(dir)).toEqual(["seed"]);
    await writeFile(seed, data);
    await writeFile(target, pointer);
    await writeFile(target + ".wal", "keep");
    await expect(restoreBundledDatabase(target, seed)).rejects.toThrow("WAL");
    expect(await readFile(target, "utf8")).toBe(pointer);
  });
});
