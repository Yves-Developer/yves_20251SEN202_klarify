import { Badge } from "@/components/ui/badge";
import { cn } from "@/lib/utils";

// Black and white only: the word carries the meaning, the style only groups it
const STYLES: Record<string, string> = {
  APPROVED: "bg-foreground text-background",
  ALLOWED: "border-muted-foreground/60 bg-background text-foreground",
  DENIED: "bg-foreground text-background",
  IN_REVIEW: "border-muted-foreground/60 bg-background text-foreground",
  NEEDS_REWORK: "border-dashed border-muted-foreground/60 bg-background text-foreground",
  FLAGGED: "border-dashed border-muted-foreground/60 bg-background text-foreground",
  PENDING: "bg-muted text-muted-foreground",
  ARCHIVED: "bg-muted text-muted-foreground line-through",
};

export function StatusBadge({ status }: { status: string }) {
  return <Badge className={cn("rounded-sm font-mono text-[11px]", STYLES[status])}>{status}</Badge>;
}
