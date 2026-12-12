import { Archive, Undo2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { AudioPlayer } from "@/components/klarify/audio-player";
import { Notice } from "@/components/klarify/notice";
import { query } from "@/lib/db";
import { readParams, type SearchParams } from "@/lib/params";
import { requireUser } from "@/lib/session";
import { resolveFlag } from "../actions";

type FlagRow = {
  FLAG_ID: number; CLIP_CODE: string; FILE_NAME: string; FLAGGED_BY: string;
  ERROR_CODE: string; REASON: string; CREATED: string;
};

export default async function AdminPage({ searchParams }: { searchParams: SearchParams }) {
  await requireUser("ADMIN");
  const { ok, err } = await readParams(searchParams);
  const flags = await query<FlagRow>(
    `SELECT flag_id, clip_code, file_name, flagged_by, error_code, reason,
            TO_CHAR(created_at, 'DD-Mon-YYYY HH24:MI') AS created
     FROM   vw_open_flags ORDER BY created_at`
  );

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-xl">Open flags ({flags.length})</CardTitle>
        <CardDescription>
          Return a clip to the queue if it can be corrected, or archive it if the audio is unusable.
          Each decision calls pkg_klarify.resolve_flag.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <Notice ok={ok} err={err} />
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Clip</TableHead><TableHead>Audio</TableHead><TableHead>Flagged by</TableHead>
              <TableHead>Type</TableHead><TableHead>Reason</TableHead><TableHead>Decision</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {flags.map((f) => (
              <TableRow key={f.FLAG_ID}>
                <TableCell>
                  <div className="font-mono">{f.CLIP_CODE}</div>
                  <div className="text-xs text-muted-foreground">{f.CREATED}</div>
                </TableCell>
                <TableCell className="min-w-56"><AudioPlayer fileName={f.FILE_NAME} /></TableCell>
                <TableCell>{f.FLAGGED_BY}</TableCell>
                <TableCell>{f.ERROR_CODE}</TableCell>
                <TableCell className="max-w-64 whitespace-normal">{f.REASON}</TableCell>
                <TableCell>
                  <form action={resolveFlag} className="flex gap-2">
                    <input type="hidden" name="flag_id" value={f.FLAG_ID} />
                    <Button type="submit" size="sm" variant="outline" name="resolution" value="RETURNED"><Undo2 /> Return</Button>
                    <Button type="submit" size="sm" variant="destructive" name="resolution" value="ARCHIVED"><Archive /> Archive</Button>
                  </form>
                </TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </CardContent>
    </Card>
  );
}
