// Serves one WAV file from AUDIO_DIR. Only names in the dataset format are accepted,
// so a request cannot read any other file (no path traversal).
import { readFile } from "node:fs/promises";
import path from "node:path";

const VALID_NAME = /^TTS \d{1,3}_\d{1,4}\.wav$/;

export async function GET(request: Request, { params }: { params: Promise<{ name: string }> }) {
  const { name } = await params;
  if (!VALID_NAME.test(name)) {
    return new Response("Invalid file name", { status: 400 });
  }

  let data: Buffer;
  try {
    data = await readFile(path.join(process.env.AUDIO_DIR ?? "", name));
  } catch {
    return new Response("Audio file not found", { status: 404 });
  }

  // Byte ranges let the browser seek inside the clip (needed by Safari)
  const range = /bytes=(\d*)-(\d*)/.exec(request.headers.get("range") ?? "");
  if (range) {
    const start = range[1] ? Number(range[1]) : 0;
    const end = range[2] ? Math.min(Number(range[2]), data.length - 1) : data.length - 1;
    return new Response(new Uint8Array(data.subarray(start, end + 1)), {
      status: 206,
      headers: {
        "Content-Type": "audio/wav",
        "Content-Range": `bytes ${start}-${end}/${data.length}`,
        "Accept-Ranges": "bytes",
        "Content-Length": String(end - start + 1),
      },
    });
  }
  return new Response(new Uint8Array(data), {
    headers: { "Content-Type": "audio/wav", "Accept-Ranges": "bytes", "Content-Length": String(data.length) },
  });
}
