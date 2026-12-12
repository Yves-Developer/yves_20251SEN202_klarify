import { ShieldAlert } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { Notice } from "@/components/klarify/notice";
import { StatusBadge } from "@/components/klarify/status-badge";
import { query } from "@/lib/db";
import { readParams, type SearchParams } from "@/lib/params";
import { requireUser } from "@/lib/session";
import { bypassTest } from "../actions";

type DailyRow = { DAY: string; WHO: string; DENIED: number };
type AuditRow = {
  AUDIT_ID: number; AT: string; DB_USER: string; APP_USER: string | null;
  TABLE_NAME: string; OPERATION: string; RESULT: string; MESSAGE: string;
};

export default async function SecurityPage({ searchParams }: { searchParams: SearchParams }) {
  await requireUser("ADMIN");
  const { ok, err } = await readParams(searchParams);
  const [daily, recent, [totals]] = await Promise.all([
    query<DailyRow>(
      `SELECT TO_CHAR(action_day, 'Dy DD-Mon-YYYY') AS day, who, denied
       FROM vw_denied_daily ORDER BY action_day DESC, denied DESC FETCH FIRST 15 ROWS ONLY`
    ),
    query<AuditRow>(
      `SELECT audit_id, TO_CHAR(action_time, 'DD-Mon HH24:MI:SS') AS at, db_user, app_user,
              table_name, operation, result, message
       FROM vw_audit_recent ORDER BY audit_id DESC FETCH FIRST 20 ROWS ONLY`
    ),
    query<{ TOTAL: number; DENIED: number }>(
      `SELECT COUNT(*) AS total, NVL(SUM(CASE WHEN result = 'DENIED' THEN 1 ELSE 0 END), 0) AS denied
       FROM vw_audit_recent`
    ),
  ]);
  const kpis = [
    ["Audited attempts", totals.TOTAL],
    ["Denied", totals.DENIED],
    ["Allowed", totals.TOTAL - totals.DENIED],
  ] as const;

  return (
    <div className="space-y-6">
      <h1 className="text-2xl font-semibold">Security monitoring</h1>
      <div className="grid gap-4 sm:grid-cols-3">
        {kpis.map(([label, value]) => (
          <Card key={label} size="sm">
            <CardContent>
              <p className="text-sm text-muted-foreground">{label}</p>
              <p className="text-3xl font-semibold tabular-nums">{value}</p>
            </CardContent>
          </Card>
        ))}
      </div>

      <Card>
        <CardHeader>
          <CardTitle>Can the app bypass the rules?</CardTitle>
          <CardDescription>
            KLARIFY_APP has no INSERT, UPDATE or DELETE privilege on any table. It can only read views and call procedures.
          </CardDescription>
        </CardHeader>
        <CardContent className="space-y-3">
          <form action={bypassTest}>
            <Button type="submit" variant="outline"><ShieldAlert /> Try a direct UPDATE on CLIPS</Button>
          </form>
          <Notice ok={ok} err={err} />
        </CardContent>
      </Card>

      <div className="grid gap-6 lg:grid-cols-[1fr_2fr]">
        <Card>
          <CardHeader>
            <CardTitle>Denied attempts per user per day</CardTitle>
            <CardDescription>From vw_denied_daily</CardDescription>
          </CardHeader>
          <CardContent>
            <Table>
              <TableHeader>
                <TableRow><TableHead>Day</TableHead><TableHead>User</TableHead><TableHead className="text-right">Denied</TableHead></TableRow>
              </TableHeader>
              <TableBody>
                {daily.map((d) => (
                  <TableRow key={`${d.DAY}-${d.WHO}`}>
                    <TableCell>{d.DAY}</TableCell><TableCell>{d.WHO}</TableCell>
                    <TableCell className="text-right tabular-nums">{d.DENIED}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </CardContent>
        </Card>
        <Card>
          <CardHeader>
            <CardTitle>Latest audit log rows</CardTitle>
            <CardDescription>DML_AUDIT_LOG, written by the Phase VI triggers (Kigali time)</CardDescription>
          </CardHeader>
          <CardContent>
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>ID</TableHead><TableHead>Time</TableHead><TableHead>DB user</TableHead>
                  <TableHead>App user</TableHead><TableHead>Table</TableHead><TableHead>Op</TableHead>
                  <TableHead>Result</TableHead><TableHead>Message</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {recent.map((r) => (
                  <TableRow key={r.AUDIT_ID}>
                    <TableCell>{r.AUDIT_ID}</TableCell>
                    <TableCell className="whitespace-nowrap">{r.AT}</TableCell>
                    <TableCell>{r.DB_USER}</TableCell>
                    <TableCell>{r.APP_USER ?? "–"}</TableCell>
                    <TableCell>{r.TABLE_NAME}</TableCell>
                    <TableCell>{r.OPERATION}</TableCell>
                    <TableCell><StatusBadge status={r.RESULT} /></TableCell>
                    <TableCell className="min-w-72 whitespace-normal text-xs">{r.MESSAGE}</TableCell>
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
