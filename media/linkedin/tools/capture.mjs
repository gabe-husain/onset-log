// Captures Onset Log screens at iPhone size (390x844 @3x), dark mode, from the local build.
import { launch, sleep } from './cdp.mjs';
import { mkdirSync } from 'node:fs';

const OUT = process.argv[2];
const URL = 'http://127.0.0.1:5181/index.html';
mkdirSync(OUT, { recursive: true });

// Shift the page clock so "now" reads 2:15 PM today (example data is placed relative to now).
const target = new Date(); target.setHours(14, 15, 0, 0);
const OFFSET = target.getTime() - Date.now();
const clockShift = `(() => { const off = ${OFFSET}; const _D = Date; class D extends _D { constructor(...a) { if (a.length === 0) super(_D.now() + off); else super(...a); } static now() { return _D.now() + off; } } window.Date = D; })();`;

const b = await launch();
const { send, evaluate, shot } = b;
await send('Emulation.setDeviceMetricsOverride', { width: 390, height: 844, deviceScaleFactor: 3, mobile: true });
await send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: 'dark' }] });
await send('Page.addScriptToEvaluateOnNewDocument', { source: clockShift });
await send('Page.navigate', { url: URL });
await sleep(1500);

const js = s => evaluate(`(async () => { const wait = ms => new Promise(r => setTimeout(r, ms)); const $ = q => document.querySelector(q); const tab = v => $('[data-act="tab"][data-v="' + v + '"]').click(); ${s} })()`);

// 1. Welcome / privacy screen
await shot(`${OUT}/01-welcome.png`);

// Start with example data, then present it as regular entries (hides the "Example" banner and tags; nothing is saved).
await js(`$('[data-act="startLocal"]').click(); await wait(1200);
  S.doses.forEach(d => d.example = false); S.checkins.forEach(c => c.example = false);
  const cof = S.doses.find(d => d.sid === 'caffeine' && Date.now() - d.t < 3 * 3600e3); if (cof) { cof.marks = { onset: 18 }; }
  render(); window.scrollTo(0, 0); await wait(400);`);
await sleep(600);

// 2. Now screen
await shot(`${OUT}/02-now.png`);

// 3. Now screen scrolled to the active dose cards
await js(`const h = [...document.querySelectorAll('h2')].find(x => x.textContent === 'Active'); window.scrollTo(0, h.getBoundingClientRect().top + scrollY - 70); await wait(300);`);
await shot(`${OUT}/03-active-doses.png`);

// 4. Log sheet with safety warnings (caffeine over limits)
await js(`window.scrollTo(0, 0); $('[data-act="logDose"]').click(); await wait(300);
  const a = $('#f_amt'); a.value = 350; a.dispatchEvent(new Event('input', { bubbles: true })); await wait(300);`);
await sleep(300);
await shot(`${OUT}/04-safety-warning.png`);

// 5. Combination warning (Benadryl while Zyrtec is active)
await js(`const s = $('#f_sid'); s.value = 'diphenhydramine'; s.dispatchEvent(new Event('change', { bubbles: true })); await wait(300);`);
await sleep(300);
await shot(`${OUT}/05-combination-warning.png`);
await js(`$('[data-act="closeSheet"]').click(); await wait(200);`);

// 6. Insights for caffeine (top) and 7. response chart
await js(`tab('insights'); await wait(400); const c = [...document.querySelectorAll('[data-act="isub"]')].find(x => x.dataset.v === 'caffeine'); c && c.click(); await wait(400); window.scrollTo(0, 0);`);
await sleep(500);
await shot(`${OUT}/06-insights.png`);
await js(`const h = [...document.querySelectorAll('h2')].find(x => x.textContent.startsWith('How you felt')); window.scrollTo(0, h.getBoundingClientRect().top + scrollY - 90); await wait(300);`);
await sleep(300);
await shot(`${OUT}/07-response-chart.png`);

// 8. Substance editor with curve preview
await js(`tab('library'); await wait(300); $('[data-act="editSub"][data-id="caffeine"]').click(); await wait(400);`);
await sleep(400);
await shot(`${OUT}/08-substance-editor.png`);
await js(`$('[data-act="closeSheet"]').click(); await wait(200);`);

// 9. Safety & emergency screen
await js(`tab('now'); await wait(300); $('[data-act="emergency"]').click(); await wait(400);`);
await sleep(400);
await shot(`${OUT}/09-safety-screen.png`);
await js(`$('[data-act="closeSheet"]').click(); await wait(200);`);

// 10. Journal
await js(`tab('journal'); await wait(400); window.scrollTo(0, 0);`);
await sleep(300);
await shot(`${OUT}/10-journal.png`);

// 11. Settings privacy section
await js(`tab('settings'); await wait(400); window.scrollTo(0, 0);`);
await sleep(300);
await shot(`${OUT}/11-settings-privacy.png`);

b.close();
console.log('captured to', OUT);
