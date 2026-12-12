// Demo sign-in: the cookie holds only a user id, which is checked against VW_APP_USERS on every request.
// The procedures check each user's role and status again, so the cookie cannot grant extra rights.
import "server-only";
import { cache } from "react";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { query } from "./db";

export const COOKIE = "klarify_user_id";

export type Role = "CONTRIBUTOR" | "REVIEWER" | "ADMIN";

export type AppUser = {
  USER_ID: number;
  USERNAME: string;
  FULL_NAME: string;
  ROLE: Role;
};

// cache(): the layout and the page share one lookup per request
export const currentUser = cache(async (): Promise<AppUser | null> => {
  const id = Number((await cookies()).get(COOKIE)?.value);
  if (!Number.isInteger(id) || id <= 0) return null;
  const rows = await query<AppUser>(
    `SELECT user_id, username, full_name, role
     FROM   vw_app_users
     WHERE  user_id = :id AND is_active = 'Y'`,
    { id }
  );
  return rows[0] ?? null;
});

export async function requireUser(...roles: Role[]): Promise<AppUser> {
  const user = await currentUser();
  if (!user) redirect("/");
  if (roles.length && !roles.includes(user.ROLE)) redirect("/dashboard");
  return user;
}
