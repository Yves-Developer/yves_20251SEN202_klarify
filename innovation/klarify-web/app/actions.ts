"use server";
// Every change goes through a PL/SQL procedure. The app checks nothing itself:
// roles, statuses and the weekday/holiday rule are enforced in the database.
import oracledb from "oracledb";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { withConnection, query, oracleMessage } from "@/lib/db";
import { currentUser, COOKIE, type AppUser } from "@/lib/session";

type Message = { ok?: string; err?: string };
type OutBinds = Record<string, string | number>;

const OUT_NUMBER = { dir: oracledb.BIND_OUT, type: oracledb.NUMBER };
const OUT_TEXT = { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 20 };

function back(path: string, params: Record<string, string | number | undefined>): never {
  const qs = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined && value !== "") qs.set(key, String(value));
  }
  redirect(qs.size ? `${path}?${qs}` : path);
}

function text(formData: FormData, name: string): string {
  return String(formData.get(name) ?? "").trim();
}

// Runs one PL/SQL block for the signed-in user and returns a message for the page
async function callAs(
  user: AppUser,
  plsql: string,
  binds: oracledb.BindParameters,
  success: (out: OutBinds) => string
): Promise<Message> {
  try {
    const result = await withConnection(user.USERNAME, (conn) => conn.execute<OutBinds>(plsql, binds));
    return { ok: success((result.outBinds ?? {}) as OutBinds) };
  } catch (err) {
    return { err: oracleMessage(err) };
  }
}

async function signedIn(): Promise<AppUser> {
  const user = await currentUser();
  if (!user) redirect("/");
  return user;
}

export async function signIn(formData: FormData) {
  const id = Number(formData.get("user_id"));
  const rows = await query<{ USER_ID: number; ROLE: string }>(
    `SELECT user_id, role FROM vw_app_users WHERE user_id = :id AND is_active = 'Y'`,
    { id: Number.isInteger(id) ? id : -1 }
  );
  if (!rows.length) back("/", { err: "Unknown or inactive user" });
  (await cookies()).set(COOKIE, String(rows[0].USER_ID), { httpOnly: true, sameSite: "lax", path: "/" });
  const home: Record<string, string> = { CONTRIBUTOR: "/correct", REVIEWER: "/review", ADMIN: "/admin" };
  redirect(home[rows[0].ROLE] ?? "/dashboard");
}

export async function signOut() {
  (await cookies()).delete(COOKIE);
  redirect("/");
}

export async function requestClips() {
  const user = await signedIn();
  const msg = await callAs(
    user,
    `BEGIN prc_assign_pending_clips(:user_id, :batch); END;`,
    { user_id: user.USER_ID, batch: { dir: oracledb.BIND_INOUT, type: oracledb.NUMBER, val: 5 } },
    (out) => `${out.batch} clip(s) assigned to you by prc_assign_pending_clips`
  );
  back("/correct", msg);
}

export async function submitCorrection(formData: FormData) {
  const user = await signedIn();
  const clipId = Number(formData.get("clip_id"));
  const msg = await callAs(
    user,
    `BEGIN prc_submit_correction(:clip_id, :editor_id, :new_text, :error_code, :version_no); END;`,
    {
      clip_id: clipId,
      editor_id: user.USER_ID,
      new_text: text(formData, "new_text"),
      error_code: text(formData, "error_code") || null,
      version_no: OUT_NUMBER,
    },
    (out) => `Version ${out.version_no} saved; the clip is now IN_REVIEW`
  );
  back("/correct", { clip: msg.err ? clipId : undefined, ...msg });
}

export async function flagClip(formData: FormData) {
  const user = await signedIn();
  const clipId = Number(formData.get("clip_id"));
  const msg = await callAs(
    user,
    `BEGIN prc_flag_clip(:clip_id, :user_id, :error_code, :reason, :flag_id); END;`,
    {
      clip_id: clipId,
      user_id: user.USER_ID,
      error_code: text(formData, "error_code"),
      reason: text(formData, "reason"),
      flag_id: OUT_NUMBER,
    },
    (out) => `Flag ${out.flag_id} created; the clip is now FLAGGED`
  );
  back("/correct", { clip: msg.err ? clipId : undefined, ...msg });
}

export async function reviewVersion(formData: FormData) {
  const user = await signedIn();
  const versionId = Number(formData.get("version_id"));
  const msg = await callAs(
    user,
    `BEGIN prc_review_version(:version_id, :reviewer_id, :decision, :comment_text, :new_status); END;`,
    {
      version_id: versionId,
      reviewer_id: user.USER_ID,
      decision: text(formData, "decision"),
      comment_text: text(formData, "comment_text") || null,
      new_status: OUT_TEXT,
    },
    (out) => `Review saved; the clip is now ${out.new_status}`
  );
  back("/review", { v: msg.err ? versionId : undefined, ...msg });
}

export async function resolveFlag(formData: FormData) {
  const user = await signedIn();
  const msg = await callAs(
    user,
    `BEGIN pkg_klarify.resolve_flag(:flag_id, :admin_id, :resolution, :new_status); END;`,
    {
      flag_id: Number(formData.get("flag_id")),
      admin_id: user.USER_ID,
      resolution: text(formData, "resolution"),
      new_status: OUT_TEXT,
    },
    (out) => `Flag resolved; the clip is now ${out.new_status}`
  );
  back("/admin", msg);
}

// Security demo: the app account tries to change a table directly and Oracle refuses it
export async function bypassTest() {
  const user = await signedIn();
  const msg = await callAs(
    user,
    `UPDATE clips SET status = 'APPROVED' WHERE clip_id = 1`,
    {},
    () => "The direct UPDATE succeeded (this should never happen)"
  );
  back("/security", msg.err ? { ok: `Direct UPDATE on CLIPS refused: ${msg.err}` } : { err: msg.ok });
}
