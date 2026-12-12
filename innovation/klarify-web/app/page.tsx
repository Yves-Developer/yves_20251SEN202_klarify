import { redirect } from "next/navigation";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Label } from "@/components/ui/label";
import { NativeSelect, NativeSelectOptGroup, NativeSelectOption } from "@/components/ui/native-select";
import { Notice } from "@/components/klarify/notice";
import { query } from "@/lib/db";
import { readParams, type SearchParams } from "@/lib/params";
import { currentUser } from "@/lib/session";
import { signIn } from "./actions";

type UserRow = { USER_ID: number; USERNAME: string; FULL_NAME: string; ROLE: string };

export default async function Home({ searchParams }: { searchParams: SearchParams }) {
  if (await currentUser()) redirect("/dashboard");
  const { err } = await readParams(searchParams);
  const users = await query<UserRow>(
    `SELECT user_id, username, full_name, role FROM vw_app_users WHERE is_active = 'Y' ORDER BY role, username`
  );

  return (
    <Card className="mx-auto mt-10 max-w-md">
      <CardHeader>
        <CardTitle className="text-xl">Sign in to Klarify</CardTitle>
        <CardDescription>
          Correct and verify Kinyarwanda transcripts for text-to-speech training. This is a demo sign-in:
          every action is still checked by the database.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <Notice err={err} />
        <form action={signIn} className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="user_id">User</Label>
            <NativeSelect id="user_id" name="user_id" required defaultValue="" className="w-full">
              <NativeSelectOption value="" disabled>Choose a user</NativeSelectOption>
              {["CONTRIBUTOR", "REVIEWER", "ADMIN"].map((role) => (
                <NativeSelectOptGroup key={role} label={role}>
                  {users.filter((u) => u.ROLE === role).map((u) => (
                    <NativeSelectOption key={u.USER_ID} value={u.USER_ID}>
                      {u.USERNAME} – {u.FULL_NAME}
                    </NativeSelectOption>
                  ))}
                </NativeSelectOptGroup>
              ))}
            </NativeSelect>
          </div>
          <Button type="submit" className="w-full">Sign in</Button>
        </form>
      </CardContent>
    </Card>
  );
}
