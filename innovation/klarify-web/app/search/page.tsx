import oracledb from "oracledb";
import { Search } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { NativeSelect, NativeSelectOption } from "@/components/ui/native-select";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { Notice } from "@/components/klarify/notice";
import { oracleMessage, withConnection } from "@/lib/db";
import { readParams, type SearchParams } from "@/lib/params";
import { requireUser } from "@/lib/session";

type Line = { code: string; text: string };

// Calls the Phase VI procedure prc_search_clips. The search text is a bind variable and the
// sort column is checked by DBMS_ASSERT and a whitelist, so SQL injection fails.
async function search(username: string, text: string, sort: string) {
  return withConnection(username, async (conn) => {
    await conn.execute(`BEGIN DBMS_OUTPUT.ENABLE(NULL); END;`);
    const res = await conn.execute<{ found: number }>(
      `BEGIN prc_search_clips(:text, :sort, 25, :found); END;`,
      { text, sort, found: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER } }
    );
    // The procedure prints one line per clip: the code in 12 characters, then the text
    const lines: Line[] = [];
    for (;;) {
      const r = await conn.execute<{ line: string; status: number }>(
        `BEGIN DBMS_OUTPUT.GET_LINE(:line, :status); END;`,
        {
          line: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 32767 },
          status: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
        }
      );
      if (!r.outBinds || r.outBinds.status !== 0) break;
      lines.push({ code: r.outBinds.line.slice(0, 12).trim(), text: r.outBinds.line.slice(12) });
    }
    return { found: res.outBinds?.found ?? 0, lines };
  });
}

export default async function SearchPage({ searchParams }: { searchParams: SearchParams }) {
  const user = await requireUser();
  const { q = "", sort = "CLIP_CODE" } = await readParams(searchParams);
  let result: { found: number; lines: Line[] } | null = null;
  let err: string | undefined;
  if (q) {
    try {
      result = await search(user.USERNAME, q, sort);
    } catch (e) {
      err = oracleMessage(e);
    }
  }

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-xl">Search transcripts</CardTitle>
        <CardDescription>
          Runs <code className="font-mono">prc_search_clips</code>. An injection attempt such as{" "}
          <code className="font-mono">{"' OR '1'='1"}</code> is treated as plain text and finds nothing.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <form className="flex flex-wrap gap-2">
          <Input name="q" defaultValue={q} placeholder="Kinyarwanda word, e.g. umuganda" className="max-w-sm" />
          <NativeSelect name="sort" defaultValue={sort}>
            <NativeSelectOption value="CLIP_CODE">Sort by clip code</NativeSelectOption>
            <NativeSelectOption value="SESSION_NO">Sort by session</NativeSelectOption>
            <NativeSelectOption value="STATUS">Sort by status</NativeSelectOption>
          </NativeSelect>
          <Button type="submit"><Search /> Search</Button>
        </form>
        <Notice err={err} />
        {result && (
          <>
            <p className="text-sm text-muted-foreground">
              {result.found} clip(s) found{result.found > 25 ? ", first 25 shown" : ""}.
            </p>
            <Table>
              <TableHeader>
                <TableRow><TableHead>Clip</TableHead><TableHead>Current text</TableHead></TableRow>
              </TableHeader>
              <TableBody>
                {result.lines.map((l) => (
                  <TableRow key={l.code}>
                    <TableCell className="font-mono">{l.code}</TableCell>
                    <TableCell className="whitespace-normal">{l.text}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </>
        )}
      </CardContent>
    </Card>
  );
}
