import { readFile } from 'node:fs/promises';
import path from 'node:path';

export const dynamic = 'force-static';

export async function GET() {
  const scriptPath = path.join(process.cwd(), 'public', 'setup.sh');
  const raw = await readFile(scriptPath, 'utf8');
  // Normalize CRLF -> LF so bash on Termux/Linux never chokes on \r.
  const unixText = raw.replace(/\r\n/g, '\n');
  return new Response(unixText, {
    status: 200,
    headers: {
      'Content-Type': 'text/x-shellscript; charset=utf-8',
      'Cache-Control': 'public, max-age=300',
      'X-Content-Type-Options': 'nosniff',
    },
  });
}
