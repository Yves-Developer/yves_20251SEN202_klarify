// Horizontal bar chart in plain HTML: one series, one colour, value printed beside each bar.
// Each bar has a hover tooltip (title) and the numbers stay readable without colour.
export type Bar = { label: string; value: number; note?: string };

export function BarList({ bars, unit }: { bars: Bar[]; unit: string }) {
  const max = Math.max(1, ...bars.map((b) => b.value));
  return (
    <ul className="space-y-2">
      {bars.map((b) => (
        <li key={b.label} className="grid grid-cols-[120px_1fr_64px] items-center gap-3 text-sm"
            title={`${b.label}: ${b.value.toLocaleString()} ${unit}${b.note ? ` (${b.note})` : ""}`}>
          <span className="truncate text-muted-foreground">{b.label}</span>
          <span className="h-5 rounded-r bg-muted/60">
            <span className="block h-full rounded-r bg-primary" style={{ width: `${(b.value / max) * 100}%` }} />
          </span>
          <span className="text-right font-mono tabular-nums">{b.value.toLocaleString()}</span>
        </li>
      ))}
    </ul>
  );
}
