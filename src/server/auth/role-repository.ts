import type { DuckDBConnection } from "@duckdb/node-api";

/** DuckDB requires committed child deletions before the referenced key can be
 * removed. Keep both steps under the same exclusive application lock. */
export async function removeRole(connection: DuckDBConnection, id: string): Promise<void> {
  const removeLinks = async () => {
    await connection.run("BEGIN TRANSACTION");
    try {
      await connection.run("CREATE TEMP TABLE removed_assignments AS SELECT * FROM app_user_roles WHERE role_id=$id::UUID", { id });
      await connection.run("CREATE TEMP TABLE removed_grants AS SELECT * FROM app_role_permissions WHERE role_id=$id::UUID", { id });
      await connection.run("DELETE FROM app_user_roles WHERE role_id=$id::UUID", { id });
      await connection.run("DELETE FROM app_role_permissions WHERE role_id=$id::UUID", { id });
      await connection.run("COMMIT");
    } catch (error) {
      await connection.run("ROLLBACK");
      throw error;
    }
  };
  await removeLinks();
  try {
    await connection.run("DELETE FROM app_roles WHERE id=$id::UUID", { id });
  } catch (error) {
    await connection.run(`BEGIN TRANSACTION;
      INSERT INTO app_role_permissions BY NAME SELECT * FROM removed_grants;
      INSERT INTO app_user_roles BY NAME SELECT * FROM removed_assignments;
      COMMIT;`);
    throw error;
  } finally {
    await connection.run("DROP TABLE removed_grants; DROP TABLE removed_assignments;");
  }
}
