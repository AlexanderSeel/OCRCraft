import { readFile } from "node:fs/promises";
import { DuckDBInstance } from "@duckdb/node-api";
import { expect, it } from "vitest";
import { removeRole } from "./role-repository";

it("restores permissions and assignments after a blocked deletion, then removes only the chosen role", async () => {
  const db = await DuckDBInstance.create(":memory:");
  const connection = await db.connect();
  try {
    await connection.run("CREATE TABLE app_users (id UUID PRIMARY KEY); CREATE TABLE schema_migrations(version INTEGER PRIMARY KEY, name VARCHAR)");
    await connection.run(await readFile("src/server/db/migrations/076_custom_roles_permissions.sql", "utf8"));
    await connection.run(`INSERT INTO app_users VALUES (uuid());
      INSERT INTO app_roles(role_key, name) VALUES ('first', 'First'), ('other', 'Other');
      INSERT INTO app_role_permissions SELECT id, 'training', 'read' FROM app_roles;
      INSERT INTO app_user_roles(user_id,role_id) SELECT u.id,r.id FROM app_users u CROSS JOIN app_roles r;
      CREATE TABLE additional_reference (role_id UUID REFERENCES app_roles(id));
      INSERT INTO additional_reference SELECT id FROM app_roles WHERE role_key='first';`);
    const id = String((await connection.runAndReadAll("SELECT role_id::VARCHAR FROM additional_reference")).getRows()[0][0]);
    const links = async () => (await connection.runAndReadAll(`SELECT role_key,resource,access_level,user_id::VARCHAR,assigned_at::VARCHAR
      FROM app_roles r JOIN app_role_permissions p ON p.role_id=r.id JOIN app_user_roles a ON a.role_id=r.id ORDER BY role_key`)).getRows();
    const before = await links();
    expect(before).toHaveLength(2);
    await expect(removeRole(connection, id)).rejects.toThrow(/constraint/i);
    expect(await links()).toEqual(before);
    await connection.run("DROP TABLE additional_reference");
    await removeRole(connection, id);
    expect(await links()).toEqual([before[1]]);
    expect((await connection.runAndReadAll("SELECT role_key FROM app_roles")).getRows()).toEqual([["other"]]);
  } finally {
    connection.closeSync();
    db.closeSync();
  }
});
