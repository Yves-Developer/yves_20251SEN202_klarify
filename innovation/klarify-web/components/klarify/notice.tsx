import { CircleCheck, CircleAlert } from "lucide-react";
import { Alert, AlertDescription } from "@/components/ui/alert";

// Result of the last action: a success message (outlined), or the Oracle error raised by PL/SQL (solid black)
export function Notice({ ok, err }: { ok?: string; err?: string }) {
  if (err)
    return (
      <Alert className="border-transparent bg-foreground text-background">
        <CircleAlert />
        <AlertDescription className="font-mono text-xs text-background">{err}</AlertDescription>
      </Alert>
    );
  if (ok)
    return (
      <Alert className="border-border">
        <CircleCheck />
        <AlertDescription className="text-foreground">{ok}</AlertDescription>
      </Alert>
    );
  return null;
}
