import { readFileSync, statSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { launchBrowser } from './pw.mjs';

const html = process.argv[2];
const out = process.argv[3];

if (!html || !out) {
  console.error('usage: node shoot.mjs <today.html> <out.png>');
  process.exit(2);
}

const browser = await launchBrowser();
const ctx = await browser.newContext({
  viewport: { width: 1280, height: 800 },
  deviceScaleFactor: 1,
});
const page = await ctx.newPage();
const errors = [];
page.on('pageerror', (e) => errors.push(String(e)));
page.on('console', (m) => {
  if (m.type() === 'error') errors.push('console: ' + m.text());
});

await page.goto(pathToFileURL(html).href, { waitUntil: 'load' });
await page.evaluate(() => document.fonts && document.fonts.ready);
await page.waitForTimeout(400);
await page.screenshot({ path: out });

const buf = readFileSync(out);
const width = buf.readUInt32BE(16);
const height = buf.readUInt32BE(20);
const overflow = await page.evaluate(() => ({
  scrollW: document.documentElement.scrollWidth,
  scrollH: document.documentElement.scrollHeight,
  clientW: document.documentElement.clientWidth,
  clientH: document.documentElement.clientHeight,
}));

console.log(JSON.stringify({
  out,
  width,
  height,
  bytes: statSync(out).size,
  overflow,
  errors,
}, null, 2));

await browser.close();
