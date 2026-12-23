import "server-only";

import { ensureDatabaseReady } from "@/server/db/database-ready";
import { withDuckDbConnection } from "@/server/db/duckdb";
import {
  listExercises,
  type ExerciseListItem,
} from "@/server/exercises/exercise-repository";
import { runBm25ExerciseSearch } from "./exercise-search-core";
import type { SearchRankingWeights } from "./search-profile-core";
import type { SearchLocale } from "./exercise-search-documents";
import { getActiveSearchProfile } from "./search-profile-repository";

export interface ExerciseSearchOptions {
  readonly eligibleIds?: readonly string[];
  readonly query?: string;
  readonly category?: string;
  readonly locale?: SearchLocale;
  readonly archived?: boolean;
  readonly limit?: number;
  readonly offset?: number;
  readonly rankingWeights?: Partial<SearchRankingWeights>;
}

function environmentRankingWeights(): Partial<SearchRankingWeights> {
  const read = (name: string): number | undefined => {
    const value = Number(process.env[name]);
    return Number.isFinite(value) ? value : undefined;
  };
  return {
    exact: read("OCRCRAFT_SEARCH_WEIGHT_EXACT"),
    prefix: read("OCRCRAFT_SEARCH_WEIGHT_PREFIX"),
    alias: read("OCRCRAFT_SEARCH_WEIGHT_ALIAS"),
  };
}

async function fallbackSearch(
  options: Required<Pick<ExerciseSearchOptions, "query" | "locale" | "archived" | "limit">> &
    Pick<ExerciseSearchOptions, "category" | "eligibleIds" | "offset">,
): Promise<readonly ExerciseListItem[]> {
  return listExercises(options);
}

/**
 * Searches the live FTS index when it is known to be healthy. A dirty/failed
 * index never hides fresh CRUD changes: OCRCraft falls back to the structured
 * repository search until an explicit index rebuild succeeds.
 */
export async function searchExercises({
  query: rawQuery = "",
  eligibleIds,
  category,
  locale = "de",
  archived = false,
  limit = 80,
  offset = 0,
  rankingWeights,
}: ExerciseSearchOptions = {}): Promise<readonly ExerciseListItem[]> {
  const query = rawQuery.trim();
  const safeLimit = Math.max(1, Math.min(limit, 200));
  const fallbackOptions = { eligibleIds, query, category, locale, archived, limit: safeLimit, offset };

  if (query.length < 2 || archived) {
    return fallbackSearch(fallbackOptions);
  }

  await ensureDatabaseReady();
  const activeProfile = rankingWeights ? null : await getActiveSearchProfile();
  const activeWeights = rankingWeights ?? (activeProfile == null || activeProfile.id === "default"
    ? environmentRankingWeights()
    : activeProfile.weights);

  try {
    const result = await withDuckDbConnection(async (connection) => {
      const stateReader = await connection.runAndReadAll(
        "SELECT status FROM search_index_state WHERE locale=$locale",
        { locale },
      );
      const status = String(stateReader.getRows()[0]?.[0] ?? "dirty");
      if (status !== "healthy") return null;

      return runBm25ExerciseSearch(connection, {
        query,
        eligibleIds,
        category,
        locale,
        limit: safeLimit,
        offset,
        rankingWeights: activeWeights,
      });
    });

    return result ?? fallbackSearch(fallbackOptions);
  } catch {
    return fallbackSearch(fallbackOptions);
  }
}
