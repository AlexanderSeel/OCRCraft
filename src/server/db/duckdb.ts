import "server-only";

import { constants } from "node:fs";
import { randomUUID } from "node:crypto";
import { copyFile, mkdir, open, readFile, rename, stat, unlink } from "node:fs/promises";
import path from "node:path";
import { createConnectionBatcher, type ConnectionBatcher } from "./connection-batch";
import {
  DuckDBInstance,
  type DuckDBConnection,
} from "@duckdb/node-api";

const defaultDatabasePath = path.join(process.cwd(), "data", "ocrcraft.duckdb");
const databasePath = process.env.OCRCRAFT_DB_PATH ?? defaultDatabasePath;
const bundledInitialDatabasePath = path.join(process.cwd(), "data", "ocrcraft.initial.duckdb");
const lockPath = `${databasePath}.write.lock`;
const lockRetryMs = 100;
const lockTimeoutMs = 30_000;

// Keep the file lock while reusing the handle. Never share results or actor data.
// Cover the pause between reading one page and choosing the next. Drop idle
// handles promptly when the batch reaches its time budget or a backup starts.
const traceDb = process.env.OCRCRAFT_TRACE_DB === "1";

function timing(stage: string, start: number) {
  console.info("[db]", Date.now(), stage, Math.round(performance.now() - start), "ms");
}

// Only a web worker benefits from keeping the file open between navigations.
// Bound even a busy batch below another process's lock timeout.
const webWorker = process.env.NEXT_RUNTIME === "nodejs" && process.env.NODE_ENV !== "test";
const idleMs = webWorker ? 12_000 : 0;
const maxBatchMs = webWorker ? 24_000 : 6000;
const maxOperations = webWorker ? 256 : 32;
const processState = globalThis as typeof globalThis & {
  __ocrcraftConnectionBatches?: Map<string, ConnectionBatcher<DuckDBConnection>>;
};
const connectionBatches = processState.__ocrcraftConnectionBatches ??= new Map();

function getConnectionBatch(): ConnectionBatcher<DuckDBConnection> {
  const key = `${path.resolve(databasePath)}:idle-${idleMs}`;
  let batch = connectionBatches.get(key);
  if (!batch) {
    batch = createConnectionBatcher((work) => runLocked(async () => {
      const start = performance.now();
      const instance = await createInstance();
      try {
        const connection = await instance.connect();
        if (traceDb) timing("open", start);
        try { await work(connection); } finally { connection.closeSync(); }
      } finally {
        const closing = performance.now();
        instance.closeSync();
        if (traceDb) timing("close", closing);
      }
    }, lockTimeoutMs), maxOperations, idleMs, maxBatchMs);
    connectionBatches.set(key, batch);
  }
  return batch;
}

async function restoreBundledInitialDatabaseIfMissing(): Promise<void> {
  if (databasePath === ":memory:") return;
  try {
    await stat(databasePath);
    return;
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code !== "ENOENT") throw error;
  }

  try {
    await stat(bundledInitialDatabasePath);
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code === "ENOENT") return;
    throw error;
  }

  await copyFile(bundledInitialDatabasePath, databasePath);
}

async function createInstance(): Promise<DuckDBInstance> {
  await mkdir(path.dirname(databasePath), { recursive: true });
  await restoreBundledInitialDatabaseIfMissing();
  try {
    return await DuckDBInstance.create(databasePath, { access_mode: "READ_WRITE" });
  } catch (error) {
    // A process killed during WAL replay can leave a WAL that DuckDB cannot
    // reopen. Preserve it for diagnosis and retry from the last checkpoint;
    // never delete it silently.
    const message = error instanceof Error ? error.message : String(error);
    if (!/WAL|replay|default database/i.test(message)) throw error;
    const walPath = `${databasePath}.wal`;
    try {
      await stat(walPath);
      const recoveryPath = `${walPath}.recovery-${Date.now()}`;
      await rename(walPath, recoveryPath);
      return await DuckDBInstance.create(databasePath, { access_mode: "READ_WRITE" });
    } catch {
      throw error;
    }
  }
}

export async function withDuckDbConnection<T>(
  operation: (connection: DuckDBConnection) => Promise<T>,
): Promise<T> {
  if (!traceDb) return getConnectionBatch().run(operation);
  const queued = performance.now();
  return getConnectionBatch().run(async connection => {
    const start = performance.now();
    try { return await operation(connection); }
    finally {
      console.info("[db]", Date.now(), operation.name || "query", Math.round(performance.now() - start), "ms queued", Math.round(start - queued));
    }
  });
}

/** Checkpoint, close for Windows file copying, back up, then reopen under one lock. */
export async function withDuckDbCheckpointBackup<T>(
  operation: (connection: DuckDBConnection, backupPath: string) => Promise<T>,
): Promise<T> {
  return withDuckDbFileLock(async () => {
    const checkpointInstance = await createInstance();
    const checkpointConnection = await checkpointInstance.connect();
    try { await checkpointConnection.run("CHECKPOINT"); }
    finally { checkpointConnection.closeSync(); checkpointInstance.closeSync(); }
    const backupPath = path.join(path.dirname(databasePath), `ocrcraft.checkpoint-backup-${Date.now()}-${randomUUID()}.duckdb`);
    await copyFile(databasePath, backupPath, constants.COPYFILE_EXCL);
    const instance = await createInstance();
    const connection = await instance.connect();
    try { return await operation(connection, backupPath); }
    finally { connection.closeSync(); instance.closeSync(); }
  });
}

/** Queue reads alongside other work so status requests cannot compete for the file. */
export async function withDuckDbReadConnection<T>(
  operation: (connection: DuckDBConnection) => Promise<T>,
): Promise<T> {
  return withDuckDbConnection(operation);
}

interface LockHandle {
  readonly close: () => Promise<void>;
}

async function processIsAlive(pid: number): Promise<boolean> {
  if (!Number.isInteger(pid) || pid <= 0) return false;
  try { process.kill(pid, 0); return true; } catch { return false; }
}

async function tryTakeLock(): Promise<LockHandle | null> {
  try {
    const file = await open(lockPath, "wx");
    await file.writeFile(JSON.stringify({ pid: process.pid, createdAt: Date.now() }), "utf8");
    return { close: async () => { await file.close(); await unlink(lockPath).catch(() => undefined); } };
  } catch (error) {
    // Windows can report EPERM instead of EEXIST while another process has
    // the lockfile open. Treat both codes as contention and keep polling.
    const code = (error as NodeJS.ErrnoException).code;
    if (code !== "EEXIST" && code !== "EPERM") throw error;
    try {
      const metadata = JSON.parse(await readFile(lockPath, "utf8")) as { pid?: number };
      if (!(await processIsAlive(Number(metadata.pid)))) await unlink(lockPath).catch(() => undefined);
    } catch {
      // Another process may be replacing the lock. The next retry will settle it.
    }
    return null;
  }
}

/** Serializes all file-backed DuckDB access across workers/processes. */
export async function withDuckDbFileLock<T>(operation: () => Promise<T>, timeoutMs = lockTimeoutMs): Promise<T> {
  getConnectionBatch().release();
  return runLocked(operation, timeoutMs);
}

async function runLocked<T>(operation: () => Promise<T>, timeoutMs: number): Promise<T> {
  await mkdir(path.dirname(lockPath), { recursive: true });
  const startedAt = Date.now();
  while (true) {
    const lock = await tryTakeLock();
    if (lock) {
      if (traceDb) console.info("[db]", Date.now(), "lock", Date.now() - startedAt, "ms");
      try { return await operation(); }
      finally { await lock.close(); }
    }
    if (Date.now() - startedAt >= timeoutMs) {
      throw new Error(`Timed out waiting for DuckDB write lock: ${lockPath}`);
    }
    await new Promise((resolve) => setTimeout(resolve, lockRetryMs));
  }
}

export function getDuckDbPath(): string {
  return databasePath;
}
