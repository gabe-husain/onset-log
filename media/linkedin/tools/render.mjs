// Renders the LinkedIn layouts from compose.html to PNGs and a carousel PDF.
import { launch, sleep } from './cdp.mjs';
import { writeFileSync } from 'node:fs';

const DIR = process.argv[2];
const base = 'file://' + DIR + '/compose.html';
const b = await launch(9334);
const { send, evaluate, shot } = b;

async function render(v, w, h, dpr, file) {
  await send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: dpr, mobile: false });
  await send('Page.navigate', { url: `${base}?v=${v}` });
  for (let i = 0; i < 50; i++) { await sleep(100); if (await evaluate('document.body && document.body.dataset.ready === "1"')) break; }
  await sleep(200);
  await shot(file);
}

await render('hero', 1200, 627, 2, `${DIR}/onset-log-post-1200x627.png`);
for (let i = 0; i < 6; i++) await render(String(i), 1080, 1350, 1, `${DIR}/carousel-${i + 1}.png`);

// Carousel as a PDF document (LinkedIn's swipeable document post): one 1080x1350 page per slide.
await send('Emulation.clearDeviceMetricsOverride');
await send('Page.navigate', { url: `${base}?v=all` });
for (let i = 0; i < 50; i++) { await sleep(100); if (await evaluate('document.body && document.body.dataset.ready === "1"')) break; }
await sleep(300);
const pdf = await send('Page.printToPDF', { paperWidth: 1080 / 96, paperHeight: 1350 / 96, marginTop: 0, marginBottom: 0, marginLeft: 0, marginRight: 0, printBackground: true, preferCSSPageSize: false });
writeFileSync(`${DIR}/onset-log-carousel.pdf`, Buffer.from(pdf.data, 'base64'));
b.close();
console.log('rendered');
