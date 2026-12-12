import Link from "next/link";
import { Check, X } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { AudioPlayer } from "@/components/klarify/audio-player";
import { Notice } from "@/components/klarify/notice";
import { query } from "@/lib/db";
import { wordDiff } from "@/lib/diff";
import { readParams, type SearchParams } from "@/lib/params";
import { requireUser } from "@/lib/session";
import { cn } from "@/lib/utils";
import { reviewVersion } from "../actions";

type QueueRow = { VERSION_ID: number; CLIP_CODE: string; VERSION_NO: number; APPROVALS: number };
type Item = QueueRow & {
  FILE_NAME: string; ORIGINAL_TEXT: string; CORRECTED_TEXT: string; EDITOR: string; ERROR_CODE: string | null;
};
type History = { REVIEWER: string; DECISION: string; COMMENT_TEXT: string | null };

const DIFF_STYLE = {
  same: "",
  added: "bg-foreground px-1 text-background",
  removed: "text-muted-foreground line-through",
};

export default async function ReviewPage({ searchParams }: { searchParams: SearchParams }) {
  const user = await requireUser("REVIEWER");
  const { v, ok, err } = await readParams(searchParams);

  // Versions edited by someone else and not yet reviewed by this reviewer
  const queue = await query<QueueRow>(
    `SELECT q.version_id, q.clip_code, q.version_no, q.approvals
     FROM   vw_review_queue q
     WHERE  q.editor_id <> :user_id
     AND    NOT EXISTS (SELECT 1 FROM vw_review_history h
                        WHERE  h.version_id = q.version_id AND h.reviewer_id = :user_id)
     ORDER  BY q.version_id DESC
     FETCH  FIRST 50 ROWS ONLY`,
    { user_id: user.USER_ID }
  );
  const selectedId = Number(v) || queue[0]?.VERSION_ID || 0;
  const [item] = await query<Item>(
    `SELECT version_id, clip_code, file_name, original_text, corrected_text, version_no,
            editor, error_code, approvals
     FROM   vw_review_queue WHERE version_id = :id`,
    { id: selectedId }
  );
  const history = item
    ? await query<History>(
        `SELECT reviewer, decision, comment_text FROM vw_review_history WHERE version_id = :id ORDER BY reviewed_at`,
        { id: selectedId }
      )
    : [];

  return (
    <div className="grid gap-6 md:grid-cols-[260px_1fr]">
      <Card>
        <CardHeader>
          <CardTitle>Review queue ({queue.length})</CardTitle>
          <CardDescription>Newest corrections by other contributors</CardDescription>
        </CardHeader>
        <CardContent>
          <ul className="max-h-[65vh] space-y-1 overflow-y-auto">
            {queue.map((q) => (
              <li key={q.VERSION_ID}>
                <Link
                  href={`/review?v=${q.VERSION_ID}`}
                  className={cn(
                    "flex items-center justify-between rounded-md px-2 py-1.5 text-sm hover:bg-muted",
                    q.VERSION_ID === selectedId && "bg-muted font-medium"
                  )}
                >
                  <span className="font-mono">{q.CLIP_CODE} · v{q.VERSION_NO}</span>
                  <Badge variant="outline">{q.APPROVALS}/2</Badge>
                </Link>
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>

      <Card>
        <CardContent className="space-y-5">
          <Notice ok={ok} err={err} />
          {!item ? (
            <p className="text-muted-foreground">Nothing to review.</p>
          ) : (
            <>
              <div>
                <h1 className="font-mono text-xl font-semibold">{item.CLIP_CODE} · version {item.VERSION_NO}</h1>
                <p className="text-sm text-muted-foreground">
                  Edited by {item.EDITOR}
                  {item.ERROR_CODE ? ` · error type ${item.ERROR_CODE}` : ""} · {item.APPROVALS} of 2 approvals
                </p>
              </div>
              <AudioPlayer fileName={item.FILE_NAME} />
              <div className="space-y-1">
                <Label className="text-muted-foreground">Original transcript</Label>
                <p className="rounded-md bg-muted px-3 py-2">{item.ORIGINAL_TEXT}</p>
              </div>
              <div className="space-y-1">
                <Label className="text-muted-foreground">Correction (removed words struck out, added words in black)</Label>
                <p className="rounded-md border px-3 py-2 leading-7">
                  {wordDiff(item.ORIGINAL_TEXT, item.CORRECTED_TEXT).map((p, i) => (
                    <span key={i}><span className={DIFF_STYLE[p.kind]}>{p.word}</span> </span>
                  ))}
                </p>
              </div>
              {history.length > 0 && (
                <p className="text-sm text-muted-foreground">
                  Earlier reviews: {history.map((h) => `${h.REVIEWER} ${h.DECISION.toLowerCase()}`).join(", ")}
                </p>
              )}
              <form action={reviewVersion} className="space-y-3">
                <input type="hidden" name="version_id" value={item.VERSION_ID} />
                <Input name="comment_text" placeholder="Comment (required when rejecting)" />
                <div className="flex gap-2">
                  <Button type="submit" name="decision" value="APPROVED"><Check /> Approve</Button>
                  <Button type="submit" name="decision" value="REJECTED" variant="destructive"><X /> Reject</Button>
                </div>
              </form>
            </>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
