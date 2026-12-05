// Opens the web demo build on each screen and saves a phone-sized screenshot.
// Used by .github/workflows/screenshots.yml
import { chromium } from 'playwright';
import { mkdirSync } from 'node:fs';

const [base, out] = process.argv.slice(2);
const shots = ['onboarding', 'home', 'scan', 'success', 'map', 'ranks', 'rewards'];
mkdirSync(out, { recursive: true });

const browser = await chromium.launch();
for (const shot of shots) {
  const page = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
  await page.goto(`${base}/?shot=${shot}`);
  await page.waitForTimeout(shot === 'map' ? 9000 : 6000);
  await page.screenshot({ path: `${out}/${shot}.png` });
  console.log('saved', shot);
  await page.close();
}
await browser.close();
