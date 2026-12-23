import "server-only";

import { applyPendingMigrations } from "./migrations";
import { validateInitialSeedCatalog } from "./seed-catalog-health";
import { seedBundledHasaneyldrmExercises } from "@/server/exercises/import/hasaneyldrm-exercises-persistence";
import { rebuildSearchOnConnection } from "../search/search-index-core";
import { getDuckDbPath, withDuckDbConnection } from "./duckdb";
import { initializeDatabaseOnce, resetDatabaseInitialization } from "./initialization-cache";
import path from "node:path";

function initializationKey() {
  return `schema144:${path.resolve(getDuckDbPath())}:${process.env.NODE_ENV ?? "development"}:${process.env.OCRCRAFT_AUTO_IMPORT_EXTERNAL_EXERCISES ?? "default"}`;
}

async function initializeDatabase(): Promise<void> {
  const applied = await applyPendingMigrations();
  await validateInitialSeedCatalog();
  if (process.env.NODE_ENV !== "test") await seedBundledHasaneyldrmExercises();
  if (applied.some((version) => [94, 96, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 140, 141, 142].includes(version))) {
    await withDuckDbConnection(async (connection) => {
      for (const locale of ["de", "en"] as const) {
        try {
          await rebuildSearchOnConnection(connection, locale);
        } catch (error) {
          // Offline installations without FTS still have structured catalog search.
          console.warn("Search rebuild after catalog upgrade failed", locale, error);
        }
      }
    });
  }
}

export function ensureDatabaseReady(): Promise<void> {
  return initializeDatabaseOnce(initializationKey(), initializeDatabase);
}

export function resetDatabaseReady(): void {
  resetDatabaseInitialization(initializationKey());
}
