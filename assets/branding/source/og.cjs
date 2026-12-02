const { chromium } = require('D:/projects/pocketllm-lite/webapp/node_modules/playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1200, height: 630 } });
  await p.setContent(`<html><head>
<link href="https://fonts.googleapis.com/css2?family=Outfit:wght@700&family=Inter:wght@500&display=block" rel="stylesheet">
<style>html,body{margin:0;width:1200px;height:630px;background:#F6F6F8}
.wrap{height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:44px}
.w{font-family:Outfit;font-weight:700;font-size:196px;letter-spacing:-8px;line-height:1;color:#141218}
.t{font-family:Inter;font-weight:500;font-size:40px;letter-spacing:-0.5px;color:#55526A}</style></head>
<body><div class="wrap"><div class="w">blorple</div><div class="t">Private AI that lives on your phone.</div></div></body></html>`);
  await p.evaluate(() => document.fonts.ready);
  await p.waitForTimeout(400);
  await p.screenshot({ path: process.argv[2] });
  await b.close();
})();
