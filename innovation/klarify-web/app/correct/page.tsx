import Link from "next/link";
import { Flag, Plus, Send } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { NativeSelect, NativeSelectOption } from "@/components/ui/native-select";
import { Separator } from "@/components/ui/separator";
import { Textarea } from "@/components/ui/textarea";
import { AudioPlayer } from "@/components/klarify/audio-player";
import { Notice } from "@/components/klarify/notice";
import { StatusBadge } from "@/components/klarify/status-badge";
import { query } from "@/lib/db";
import { readParams, type SearchParams } from "@/lib/params";
import { requireUser } from "@/lib/session";
import { cn } from "@/lib/utils";
import { flagClip, requestClips, submitCorrection } from "../actions";

type ClipRow = { CLIP_ID: number; CLIP_CODE: string; STATUS: string };
type ClipDetail = ClipRow & { FILE_NAME: string; ORIGINAL_TEXT: string; CURRENT_TEXT: string; VERSION_COUNT: number };
type ErrorType = { CODE: string; NAME: string };

export default async function CorrectPage({ searchParams }: { searchParams: SearchParams }) {
  const user = await requireUser("CONTRIBUTOR");
  const { clip, ok, err } = await readParams(searchParams);

  const clips = await query<ClipRow>(
    `SELECT clip_id, clip_code, status
     FROM   vw_clip_details
     WHERE  assigned_to = :username AND status IN ('PENDING', 'NEEDS_REWORK')
     ORDER  BY status DESC, session_no, sentence_no`,
    { username: user.USERNAME }
  );
  const selectedId = Number(clip) || clips[0]?.CLIP_ID || 0;
  const [current] = await query<ClipDetail>(
    `SELECT clip_id, clip_code, file_name, status, original_text, current_text, version_count
     FROM   vw_clip_details WHERE clip_id = :id`,
    { id: selectedId }
  );
  const errorTypes = await query<ErrorType>(`SELECT code, name FROM vw_app_error_types ORDER BY name`);

  return (
    <div className="grid gap-6 md:grid-cols-[260px_1fr]">
      <Card>
        <CardHeader>
          <CardTitle>My clips ({clips.length})</CardTitle>
          <CardDescription>Assigned to {user.USERNAME}</CardDescription>
        </CardHeader>
        <CardContent className="space-y-3">
          <form action={requestClips}>
            <Button type="submit" variant="outline" size="sm" className="w-full"><Plus /> Get 5 more clips</Button>
          </form>
          <ul className="max-h-[60vh] space-y-1 overflow-y-auto">
            {clips.map((c) => (
              <li key={c.CLIP_ID}>
                <Link
                  href={`/correct?clip=${c.CLIP_ID}`}
                  className={cn(
                    "flex items-center justify-between rounded-md px-2 py-1.5 text-sm hover:bg-muted",
                    c.CLIP_ID === selectedId && "bg-muted font-medium"
                  )}
                >
                  <span className="font-mono">{c.CLIP_CODE}</span>
                  <StatusBadge status={c.STATUS} />
                </Link>
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>

      <Card>
        <CardContent className="space-y-5">
          <Notice ok={ok} err={err} />
          {!current ? (
            <p className="text-muted-foreground">No clip selected. Ask for more clips to start.</p>
          ) : (
            <>
              <div className="flex items-center gap-3">
                <h1 className="font-mono text-xl font-semibold">{current.CLIP_CODE}</h1>
                <StatusBadge status={current.STATUS} />
              </div>
              <AudioPlayer fileName={current.FILE_NAME} />
              <div className="space-y-1">
                <Label className="text-muted-foreground">Original transcript</Label>
                <p className="rounded-md bg-muted px-3 py-2">{current.ORIGINAL_TEXT}</p>
              </div>

              <form action={submitCorrection} className="space-y-3">
                <input type="hidden" name="clip_id" value={current.CLIP_ID} />
                <div className="space-y-1">
                  <Label htmlFor="new_text">Corrected transcript (version {current.VERSION_COUNT + 1})</Label>
                  <Textarea id="new_text" name="new_text" rows={3} defaultValue={current.CURRENT_TEXT} />
                </div>
                <div className="flex flex-wrap gap-2">
                  <NativeSelect name="error_code" defaultValue="">
                    <NativeSelectOption value="">Error type (optional)</NativeSelectOption>
                    {errorTypes.map((e) => <NativeSelectOption key={e.CODE} value={e.CODE}>{e.NAME}</NativeSelectOption>)}
                  </NativeSelect>
                  <Button type="submit"><Send /> Submit correction</Button>
                </div>
              </form>

              <Separator />
              <form action={flagClip} className="space-y-2">
                <input type="hidden" name="clip_id" value={current.CLIP_ID} />
                <Label>Flag this clip as unusable</Label>
                <div className="flex flex-wrap gap-2">
                  <NativeSelect name="error_code" defaultValue="NOISE">
                    {errorTypes.map((e) => <NativeSelectOption key={e.CODE} value={e.CODE}>{e.NAME}</NativeSelectOption>)}
                  </NativeSelect>
                  <Input name="reason" placeholder="Reason, e.g. noise covers the speech" className="flex-1" />
                  <Button type="submit" variant="destructive"><Flag /> Flag clip</Button>
                </div>
              </form>
            </>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
