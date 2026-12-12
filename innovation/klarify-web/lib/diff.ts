// Word-level difference between two texts (longest common subsequence).
// Returns parts marked same, removed or added so the reviewer sees what changed.
export type DiffPart = { kind: "same" | "removed" | "added"; word: string };

export function wordDiff(before: string, after: string): DiffPart[] {
  const a = (before || "").split(/\s+/).filter(Boolean);
  const b = (after || "").split(/\s+/).filter(Boolean);
  const lcs = Array.from({ length: a.length + 1 }, () => new Array<number>(b.length + 1).fill(0));
  for (let i = a.length - 1; i >= 0; i--)
    for (let j = b.length - 1; j >= 0; j--)
      lcs[i][j] = a[i] === b[j] ? lcs[i + 1][j + 1] + 1 : Math.max(lcs[i + 1][j], lcs[i][j + 1]);

  const parts: DiffPart[] = [];
  let i = 0;
  let j = 0;
  while (i < a.length || j < b.length) {
    if (i < a.length && j < b.length && a[i] === b[j]) {
      parts.push({ kind: "same", word: a[i] });
      i++;
      j++;
    } else if (i < a.length && (j === b.length || lcs[i + 1][j] >= lcs[i][j + 1])) {
      parts.push({ kind: "removed", word: a[i] });
      i++;
    } else {
      parts.push({ kind: "added", word: b[j] });
      j++;
    }
  }
  return parts;
}
