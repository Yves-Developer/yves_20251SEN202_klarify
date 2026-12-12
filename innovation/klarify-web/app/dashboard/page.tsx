import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { BarList } from "@/components/klarify/bar-list";
import { query } from "@/lib/db";
import { requireUser } from "@/lib/session";

type StatusRow = { STATUS: string; CLIPS: number };
type ErrorRow = { CODE: string; NAME: string; CORRECTIONS: number; REJECTIONS: number; FLAGS: number };
type ReviewerRow = { USERNAME: string; REVIEWS: number; APPROVED: number; REJECTED: number; WORKLOAD_RANK: number };
type SessionRow = { SESSION_NO: number; TOTAL_CLIPS: number; APPROVED: number; IN_REVIEW: number; PCT_APPROVED: number };

const STATUS_ORDER = ["PENDING", "NEEDS_REWORK", "IN_REVIEW", "APPROVED", "FLAGGED", "ARCHIVED"];

export default async function DashboardPage() {
  await requireUser();
  const [statuses, errors, reviewers, sessions] = await Promise.all([
    query<StatusRow>(`SELECT status, clips FROM vw_status_summary`),
    query<ErrorRow>(`SELECT code, name, corrections, rejections, flags FROM vw_error_type_summary ORDER BY corrections DESC`),
    query<ReviewerRow>(`SELECT username, reviews, approved, rejected, workload_rank FROM vw_reviewer_workload ORDER BY workload_rank, username`),
    query<SessionRow>(
      `SELECT session_no, total_clips, approved, in_review, pct_approved
       FROM vw_session_progress ORDER BY pct_approved DESC, session_no FETCH FIRST 8 ROWS ONLY`
    ),
  ]);

  const count = (s: string) => statuses.find((r) => r.STATUS === s)?.CLIPS ?? 0;
  const total = statuses.reduce((sum, r) => sum + r.CLIPS, 0);
  const kpis = [
    { label: "Clips in the dataset", value: total.toLocaleString() },
    { label: "Approved (verified)", value: count("APPROVED").toLocaleString(), note: `${((100 * count("APPROVED")) / Math.max(total, 1)).toFixed(1)}% of all clips` },
    { label: "Waiting for review", value: count("IN_REVIEW").toLocaleString() },
    { label: "Flagged or archived", value: (count("FLAGGED") + count("ARCHIVED")).toLocaleString() },
  ];

  return (
    <div className="space-y-6">
      <h1 className="text-2xl font-semibold">Review progress</h1>
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        {kpis.map((k) => (
          <Card key={k.label} size="sm">
            <CardContent>
              <p className="text-sm text-muted-foreground">{k.label}</p>
              <p className="text-3xl font-semibold tabular-nums">{k.value}</p>
              {k.note && <p className="text-xs text-muted-foreground">{k.note}</p>}
            </CardContent>
          </Card>
        ))}
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <Card>
          <CardHeader>
            <CardTitle>Clips per status</CardTitle>
            <CardDescription>From vw_status_summary</CardDescription>
          </CardHeader>
          <CardContent>
            <BarList unit="clips" bars={STATUS_ORDER.map((s) => ({ label: s, value: count(s) }))} />
          </CardContent>
        </Card>
        <Card>
          <CardHeader>
            <CardTitle>Corrections per error type</CardTitle>
            <CardDescription>From vw_error_type_summary</CardDescription>
          </CardHeader>
          <CardContent>
            <BarList
              unit="corrections"
              bars={errors.map((e) => ({ label: e.NAME, value: e.CORRECTIONS, note: `${e.REJECTIONS} rejections, ${e.FLAGS} flags` }))}
            />
          </CardContent>
        </Card>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <Card>
          <CardHeader>
            <CardTitle>Reviewer workload</CardTitle>
            <CardDescription>RANK() window function in vw_reviewer_workload</CardDescription>
          </CardHeader>
          <CardContent>
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Rank</TableHead><TableHead>Reviewer</TableHead>
                  <TableHead className="text-right">Reviews</TableHead>
                  <TableHead className="text-right">Approved</TableHead>
                  <TableHead className="text-right">Rejected</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {reviewers.map((r) => (
                  <TableRow key={r.USERNAME}>
                    <TableCell>{r.WORKLOAD_RANK}</TableCell><TableCell>{r.USERNAME}</TableCell>
                    <TableCell className="text-right tabular-nums">{r.REVIEWS}</TableCell>
                    <TableCell className="text-right tabular-nums">{r.APPROVED}</TableCell>
                    <TableCell className="text-right tabular-nums">{r.REJECTED}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </CardContent>
        </Card>
        <Card>
          <CardHeader>
            <CardTitle>Most advanced recording sessions</CardTitle>
            <CardDescription>From vw_session_progress</CardDescription>
          </CardHeader>
          <CardContent>
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Session</TableHead>
                  <TableHead className="text-right">Clips</TableHead>
                  <TableHead className="text-right">Approved</TableHead>
                  <TableHead className="text-right">In review</TableHead>
                  <TableHead className="text-right">% approved</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {sessions.map((s) => (
                  <TableRow key={s.SESSION_NO}>
                    <TableCell>{s.SESSION_NO}</TableCell>
                    <TableCell className="text-right tabular-nums">{s.TOTAL_CLIPS}</TableCell>
                    <TableCell className="text-right tabular-nums">{s.APPROVED}</TableCell>
                    <TableCell className="text-right tabular-nums">{s.IN_REVIEW}</TableCell>
                    <TableCell className="text-right tabular-nums">{s.PCT_APPROVED}%</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
