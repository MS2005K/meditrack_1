// Production build: transpile with esbuild (type-checking is `npm run typecheck`).
import { build } from 'esbuild';
import { mkdirSync, writeFileSync } from 'node:fs';

await build({
  entryPoints: ['src/server.ts', 'src/bootstrap.ts'],
  outdir: 'dist',
  bundle: true,
  packages: 'external',
  platform: 'node',
  format: 'esm',
  target: 'node20',
  sourcemap: true,
});

// Guarantees Node treats dist/*.js as ES modules whatever the parent package.json says.
mkdirSync('dist', { recursive: true });
writeFileSync('dist/package.json', '{"type":"module"}\n');
// Vercel (no framework) expects an output folder; the API itself is the api/ function.
mkdirSync('public', { recursive: true });
writeFileSync('public/.keep', 'API only - see /health\n');
console.log('Build OK -> dist/');
