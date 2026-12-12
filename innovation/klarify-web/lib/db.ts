// Connection to the Klarify PDB through the KLARIFY_APP account (thin mode, no Oracle client needed).
// KLARIFY_APP can only read views and call procedures; the rules stay in PL/SQL.
import "server-only";
import oracledb, { type Connection, type Pool } from "oracledb";

oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;

const schema = process.env.ORACLE_SCHEMA || "YVES_ADMIN";
if (!/^[A-Za-z][A-Za-z0-9_]{0,29}$/.test(schema)) {
  throw new Error("ORACLE_SCHEMA is not a valid schema name");
}

const globalForPool = globalThis as unknown as { klarifyPool?: Promise<Pool> };

function getPool(): Promise<Pool> {
  globalForPool.klarifyPool ??= oracledb.createPool({
    user: process.env.ORACLE_USER,
    password: process.env.ORACLE_PASSWORD,
    connectString: process.env.ORACLE_CONNECT_STRING,
    poolMin: 1,
    poolMax: 5,
    // Unqualified names such as vw_clip_details refer to the owner's schema
    sessionCallback: async (conn: Connection, _requested: unknown, done: (err?: Error) => void) => {
      try {
        await conn.execute(`ALTER SESSION SET CURRENT_SCHEMA = ${schema}`);
        done();
      } catch (err) {
        done(err as Error);
      }
    },
  });
  return globalForPool.klarifyPool;
}

// Runs fn with a pooled connection. appUser is stored as CLIENT_IDENTIFIER,
// so the audit log records the person signed in to the app.
// The work is committed if fn succeeds and rolled back if it fails.
export async function withConnection<T>(appUser: string, fn: (conn: Connection) => Promise<T>): Promise<T> {
  const pool = await getPool();
  const conn = await pool.getConnection();
  try {
    conn.clientId = appUser;
    const result = await fn(conn);
    await conn.commit();
    return result;
  } catch (err) {
    await conn.rollback().catch(() => {});
    throw err;
  } finally {
    await conn.close();
  }
}

// Read-only query with bind variables: user input is never joined into the SQL text.
export async function query<T>(sql: string, binds: oracledb.BindParameters = {}, appUser = ""): Promise<T[]> {
  return withConnection(appUser, async (conn) => (await conn.execute<T>(sql, binds)).rows ?? []);
}

// Turns an Oracle error into a short message for the screen, keeping the ORA code.
export function oracleMessage(err: unknown): string {
  const text = err instanceof Error ? err.message : String(err);
  return text.split("\n")[0].replace(/^Error:\s*/, "");
}
