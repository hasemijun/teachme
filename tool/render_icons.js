// Renders the icon SVGs to the Android launcher PNGs.
// Usage: node tool/render_icons.js assets/icon
// Needs Node and Playwright (npm i playwright; npx playwright install chromium).
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const dir = process.argv[2] || 'assets/icon';
const res = path.join(dir, 'android', 'res');
const dens = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  async function render(svgFile, out, size) {
    const svg = fs.readFileSync(path.join(dir, svgFile), 'utf8')
      .replace('width="108" height="108"', `width="${size}" height="${size}"`);
    await page.setViewportSize({ width: size, height: size });
    await page.setContent(
      `<html><body style="margin:0;background:transparent">${svg}</body></html>`);
    fs.mkdirSync(path.dirname(out), { recursive: true });
    await page.screenshot({ path: out, omitBackground: true,
      clip: { x: 0, y: 0, width: size, height: size } });
  }
  for (const [d, k] of Object.entries(dens)) {
    const m = path.join(res, `mipmap-${d}`);
    await render('icon_legacy.svg', path.join(m, 'ic_launcher.png'), 48 * k);
    await render('icon_legacy_round.svg', path.join(m, 'ic_launcher_round.png'), 48 * k);
    await render('icon_foreground.svg', path.join(m, 'ic_launcher_foreground.png'), 108 * k);
  }
  await render('icon_full.svg', path.join(dir, 'icon_512.png'), 512);
  await browser.close();
  console.log('icons written to', res);
})();
