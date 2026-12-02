const { chromium } = require('D:/projects/pocketllm-lite/webapp/node_modules/playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const dir = process.argv[2], sizes = (process.argv[3] || '1024').split(',').map(Number);
  const only = process.argv[4];
  const b = await chromium.launch();
  const p = await b.newPage({ deviceScaleFactor: 1 });
  for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.svg') && (!only || f.includes(only)))) {
    const svg = fs.readFileSync(path.join(dir, f), 'utf8');
    for (const s of sizes) {
      await p.setViewportSize({ width: s, height: s });
      await p.setContent(`<html><body style="margin:0;background:transparent">${svg.replace(/<svg /, `<svg style="display:block;width:${s}px;height:${s}px" `)}</body></html>`);
      const out = path.join(dir, f.replace('.svg', `-${s}.png`));
      await p.screenshot({ path: out, omitBackground: true, clip: { x: 0, y: 0, width: s, height: s } });
    }
  }
  await b.close(); console.log('rendered');
})();
