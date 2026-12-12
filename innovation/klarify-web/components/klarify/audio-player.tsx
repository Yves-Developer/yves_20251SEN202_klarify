export function AudioPlayer({ fileName }: { fileName: string }) {
  return (
    <audio controls preload="none" className="h-9 w-full max-w-md" src={`/api/audio/${encodeURIComponent(fileName)}`} />
  );
}
