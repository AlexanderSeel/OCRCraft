import type { DuckDBConnection } from "@duckdb/node-api";
import { refreshExerciseSearchDocuments, type SearchLocale } from "./exercise-search-documents";

export async function rebuildSearchOnConnection(connection: DuckDBConnection, locale: SearchLocale) {
  const table = locale === "de" ? "search_documents_de" : "search_documents_en";
  const stemmer = locale === "de" ? "german" : "english";
  const stopwords = locale === "de" ? "none" : "english";

  await connection.run(
    "UPDATE search_index_state SET status='rebuilding', last_error=NULL WHERE locale=$locale",
    { locale },
  );
  try {
    await refreshExerciseSearchDocuments(connection, locale);
    await connection.run("LOAD fts");
    await connection.run(
      `PRAGMA create_fts_index('${table}', 'document_id', 'title', 'aliases', 'summary', 'tags', 'body_regions', 'equipment', 'instructions', stemmer='${stemmer}', stopwords='${stopwords}', strip_accents=1, lower=1, overwrite=1)`,
    );
    const countReader = await connection.runAndReadAll(`SELECT count(*) FROM ${table}`);
    const count = Number(countReader.getRows()[0]?.[0] ?? 0);
    await connection.run(
      "UPDATE search_index_state SET status='healthy', last_rebuilt_at=current_timestamp, indexed_document_count=$count, last_error=NULL WHERE locale=$locale",
      { locale, count },
    );
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    await connection.run(
      "UPDATE search_index_state SET status='failed', last_error=$message WHERE locale=$locale",
      { locale, message },
    );
    throw error;
  }
}
