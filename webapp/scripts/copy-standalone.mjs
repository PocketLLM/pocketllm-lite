/**
 * Copy the static assets into the standalone server output.
 *
 * The original build script used Unix `cp`, which fails on Windows. Node's
 * fs.cpSync does the same job on every platform.
 */
import { cpSync, existsSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';

const root = process.cwd();
const standalone = join(root, '.next', 'standalone');

if (!existsSync(standalone)) {
  console.log('[copy-standalone] no standalone output, nothing to copy');
  process.exit(0);
}

mkdirSync(join(standalone, '.next'), { recursive: true });
cpSync(join(root, '.next', 'static'), join(standalone, '.next', 'static'), {
  recursive: true,
});
cpSync(join(root, 'public'), join(standalone, 'public'), { recursive: true });
console.log('[copy-standalone] static assets copied into .next/standalone');
