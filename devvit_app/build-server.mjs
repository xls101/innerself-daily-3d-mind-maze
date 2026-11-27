import path from 'node:path';
import { createRequire } from 'node:module';
import { execSync } from 'node:child_process';

const req = createRequire(import.meta.url);
let esbuildPath;
try {
  esbuildPath = req.resolve('esbuild');
} catch {
  const globalRoot = execSync('npm root -g', { encoding: 'utf8' }).trim();
  const candidates = [
    path.join(globalRoot, 'esbuild'),
    path.join(globalRoot, 'devvit', 'node_modules', 'esbuild'),
  ];
  for (const c of candidates) {
    try {
      esbuildPath = req.resolve(c);
      break;
    } catch {}
  }
}

if (!esbuildPath) {
  throw new Error('Could not locate esbuild for Devvit build.');
}

const esbuild = await import(esbuildPath);

// 1. 打包 Devvit Web 服务端 (dist/server/index.cjs)
await esbuild.build({
  entryPoints: ['src/server.ts'],
  outfile: 'dist/server/index.cjs',
  bundle: true,
  platform: 'node',
  format: 'cjs',
  target: 'node20',
  minify: true,
  sourcemap: false,
});
console.log('Built dist/server/index.cjs successfully.');

// 2. 打包贴外毫秒级极速封面卡片客户端脚本 (webroot/splash.js)
await esbuild.build({
  entryPoints: ['src/splash.ts'],
  outfile: 'webroot/splash.js',
  bundle: true,
  platform: 'browser',
  format: 'iife',
  target: 'es2020',
  minify: true,
  sourcemap: false,
});
console.log('Built webroot/splash.js successfully.');
