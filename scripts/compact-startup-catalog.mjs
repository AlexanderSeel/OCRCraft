import { DuckDBInstance } from "@duckdb/node-api";

const identifier = (value) => '"' + value.replaceAll('"', '""') + '"';
const literal = (value) => "'" + value.replaceAll("'", "''") + "'";
const qualified = (schema, table) => identifier(schema) + "." + identifier(table);

// DuckDB's bulk database copy can load children before their referenced rows.
// Copy the schema once, then populate parents first without disabling constraints.
async function orderedTables(connection) {
  const tables = await connection.runAndReadAll(`
    SELECT schema_name, table_name FROM duckdb_tables()
    WHERE database_name='catalog_source' ORDER BY schema_name, table_name`);
  const dependencies = await connection.runAndReadAll(`
    SELECT schema_name, table_name, referenced_table FROM duckdb_constraints()
    WHERE database_name='catalog_source' AND constraint_type='FOREIGN KEY'`);
  const remaining = new Map(tables.getRows().map(([schema, table]) => [qualified(schema, table), new Set()]));
  for (const [schema, table, parent] of dependencies.getRows()) {
    remaining.get(qualified(schema, table)).add(qualified(schema, parent));
  }
  const ordered = [];
  while (remaining.size) {
    const next = [...remaining].find(([, parents]) => [...parents].every((key) => !remaining.has(key)));
    if (!next) throw new Error("Circular dependencies in startup catalog: " + [...remaining.keys()].join(", "));
    ordered.push(next[0]);
    remaining.delete(next[0]);
  }
  return ordered;
}

// A new file excludes deleted rows and free pages from the staging database.
// Smaller blocks reduce unused space across the catalog's many small indexes.
export async function compactStartupCatalog(sourcePath, targetPath) {
  const instance = await DuckDBInstance.create(":memory:");
  const connection = await instance.connect();
  try {
    await connection.run(`ATTACH ${literal(sourcePath)} AS catalog_source (READ_ONLY)`);
    await connection.run(`ATTACH ${literal(targetPath)} AS compact (BLOCK_SIZE 16384)`);
    await connection.run("COPY FROM DATABASE catalog_source TO compact (SCHEMA)");
    const tables = await orderedTables(connection);
    for (const table of tables) {
      await connection.run(`INSERT INTO compact.${table} SELECT * FROM catalog_source.${table}`);
    }
    await connection.run("CHECKPOINT compact");
    await connection.run("DETACH compact");
    await connection.run(`ATTACH ${literal(targetPath)} AS compact (READ_ONLY)`);
    for (const table of tables) {
      // EXCEPT ALL preserves multiplicity. Equal counts also rule out extra rows.
      const result = await connection.runAndReadAll(`
        SELECT (SELECT count(*) FROM catalog_source.${table}) = (SELECT count(*) FROM compact.${table})
          AND NOT EXISTS (SELECT * FROM catalog_source.${table} EXCEPT ALL SELECT * FROM compact.${table})`);
      if (!result.getRows()[0][0]) throw new Error("Startup catalog differs after copying " + table);
    }
  } finally {
    connection.closeSync();
    instance.closeSync();
  }
}
