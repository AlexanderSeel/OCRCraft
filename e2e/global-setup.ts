import { createBrowserSession, SESSION_SECONDS } from "../src/server/auth/identity-assertion";
import { hashPassword } from "../src/server/auth/password";
import { copyFile, mkdir, rm, stat, writeFile } from "node:fs/promises";
import path from "node:path";
import { DuckDBInstance } from "@duckdb/node-api";

const storageStatePath = path.join(process.cwd(), "e2e", ".auth", "storage-state.json");
const e2eDatabasePath = process.env.OCRCRAFT_E2E_DB_PATH ?? path.join(process.cwd(), "e2e", ".auth", "ocrcraft-e2e.duckdb");
const bundledInitialDatabasePath = path.join(process.cwd(), "data", "ocrcraft.initial.duckdb");

async function resolveE2eSourceDatabase(): Promise<string> {
  const configured = process.env.OCRCRAFT_E2E_SOURCE_DB_PATH ?? process.env.OCRCRAFT_DB_PATH;
  if (configured) return configured;
  await stat(bundledInitialDatabasePath);
  return bundledInitialDatabasePath;
}

export default async function globalSetup(): Promise<void> {
  const sourceDatabasePath = await resolveE2eSourceDatabase();
  await mkdir(path.dirname(e2eDatabasePath), { recursive: true });
  await rm(e2eDatabasePath, { force: true });
  await rm(`${e2eDatabasePath}.wal`, { force: true });
  await copyFile(sourceDatabasePath, e2eDatabasePath);

  const instance = await DuckDBInstance.create(e2eDatabasePath, { access_mode: "READ_WRITE" });
  const connection = await instance.connect();
  try {

    const email = "e2e@ocrcraft.local";
    const e2eUserResult = await connection.runAndReadAll(
      "SELECT id::VARCHAR FROM app_users WHERE lower(email)=lower($email) LIMIT 1",
      { email },
    );
    if (e2eUserResult.getRows().length === 0) {
      await connection.run(
        `INSERT INTO app_users (email,display_name,role,active)
         VALUES ($email,'OCRCraft E2E','super_admin',true)`,
        { email },
      );
    } else {
      await connection.run(
        `UPDATE app_users
         SET display_name='OCRCraft E2E',role='super_admin',active=true,updated_at=current_timestamp
         WHERE lower(email)=lower($email)`,
        { email },
      );
    }

    await connection.run(
      "UPDATE app_users SET username='test.login',password_hash=$hash WHERE email=$email",
      { hash: hashPassword("test-only-e2e-password"), email },
    );
    await connection.run(
      "INSERT OR REPLACE INTO app_auth_settings (id,club_access_code,updated_at) VALUES (1,'ocrcraft-e2e-access',current_timestamp)",
    );

    const issuedAt = Math.floor(Date.now() / 1000);
    await mkdir(path.dirname(storageStatePath), { recursive: true });
    await writeFile(storageStatePath, JSON.stringify({
      cookies: [{
        name: "ocrcraft-actor",
        value: createBrowserSession(email, issuedAt),
        domain: "127.0.0.1",
        path: "/",
        httpOnly: true,
        secure: false,
        sameSite: "Lax",
        expires: issuedAt + SESSION_SECONDS,
      }],
      origins: [],
    }), "utf8");
  } finally {
    connection.closeSync();
    instance.closeSync();
  }
}
