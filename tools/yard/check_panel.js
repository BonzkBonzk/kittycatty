// 测试面板（play/yard-test/test.js）的按钮，每一个按了都要看得到变化，或有一句提示。用手机大小、手指点，存档不碰别人的。
// node tools/yard/check_panel.js        （要有 playwright；自己开一个小网页服务器）
const http = require('http'), fs = require('fs'), path = require('path'), { chromium, devices } = require('playwright');
const ROOT = path.join(__dirname, '../..'), TYPE = { html: 'text/html', js: 'text/javascript', wasm: 'application/wasm', png: 'image/png', jpg: 'image/jpeg', json: 'application/json', css: 'text/css' };
const server = http.createServer((q, r) => {
  let f = path.join(ROOT, decodeURIComponent(new URL(q.url, 'http://x').pathname)); if (f.endsWith('/')) f += 'index.html';
  fs.readFile(f, (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': TYPE[f.split('.').pop()] || 'application/octet-stream' }); r.end(d); });
});
const DAY = 86400e3, date = n => new Date(Date.now() - n * DAY).toISOString().slice(0, 10);
const cat = came => ({ name: '奶油', body: 'mid', love: 30, care: { at: Math.floor(Date.now() / 1000) - 3600, full: 60, came } });
const old = came => ({ v: 1, coins: 500, own: { box: 1, litter: 1 }, cats: { c1: cat(came) }, grow: { lv: 5 } });
let bad = 0; const ok = (n, y) => { bad += !y; console.log((y ? '合格  ' : '不合格  ') + n); };
(async () => {
  await new Promise(r => server.listen(0, r));
  const b = await chromium.launch({ args: ['--use-gl=swiftshader'] });
  // 存档, 时钟已经往前跳了几天, 要不要试每一个按钮
  for (const [who, save, off, all] of [['旧存档，昨天来的', old(date(1)), 0, true], ['旧存档，来了 10 天', old(date(10)), 0], ['旧存档，时间按到 9 天后', old(date(1)), 9]]) {
    const c = await b.newContext({ ...devices['iPhone 14 Pro Max'], deviceScaleFactor: 1 }), p = await c.newPage(), errs = [];
    p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (/ERROR/.test(m.text())) errs.push(m.text()); });
    await p.addInitScript(([s, o]) => { try { if (self === top && !sessionStorage.i) { sessionStorage.i = 1; localStorage.setItem('kittycatty_test', JSON.stringify(s)); localStorage.setItem('kittycatty_test_clock', String(o)); } } catch (e) {} }, [save, off * DAY]);
    const go = async () => { await p.goto(`http://localhost:${server.address().port}/play/yard-test/`); await p.waitForFunction(() => window.catYard, null, { timeout: 90000 }); await p.waitForTimeout(2500); };
    await go();
    const data = () => p.evaluate(() => { catYard('save'); return JSON.parse(localStorage.kittycatty_test); });
    const line = () => p.textContent('#kt .top span');
    const press = async (tab, id) => {
      if (!await p.locator('#kt.on').count()) await p.tap('#kt>button');
      await p.locator('#kt .tabs button').filter({ hasText: new RegExp('^' + tab + '$') }).tap();
      await p.locator(`[data-do=${id}]`).tap(); await p.waitForTimeout(900);
    };
    const first = await data(), pic = () => p.screenshot({ clip: { x: 0, y: 130, width: 430, height: 430 } });
    let a = await pic(); await press('猫', 'kitten'); let d = await data();
    ok(`${who}：换成小猫，存档真的换了，有说「${await line()}」`, d.cats.c1.age === 'kitten' && /小猫/.test(await line()) && !a.equals(await pic()));
    for (let i = 0; i < 9; i++) await press('时间', i % 2 ? 'a' : 'n');
    await press('时间', 'real'); await press('庭院', 'coins');
    d = await data(); ok(`${who}：时间再跳 9 次、回到真实时间，还是小猫`, d.cats.c1.age === 'kitten');
    ok(`${who}：进度没有不见`, d.cats.c1.name === '奶油' && d.coins === first.coins + 500 && d.grow.lv === first.grow.lv);
    await go(); d = await data(); ok(`${who}：关掉重开还是小猫`, d.cats.c1.age === 'kitten');
    await press('猫', 'kitten'); ok(`${who}：已经是小猫再按，说「${await line()}」`, /已经是小猫/.test(await line()));
    await press('猫', 'adult'); ok(`${who}：换回中猫，说「${await line()}」`, (await data()).cats.c1.age === 'adult' && /中猫/.test(await line()));
    if (all) for (const [tab, id] of await p.evaluate(() => { const t = [...document.querySelectorAll('#kt .tabs button')].map(x => x.textContent); return [...document.querySelectorAll('#kt .r')].flatMap((r, i) => [...r.children].map(x => [t[i], x.dataset.do])); })) {
      if (['story', 'ten', 'back', 'fresh', 'kitten', 'adult'].includes(id)) continue;          // 会离开庭院的，故事那边另外试
      const s = JSON.stringify((({ cats, grow, coins, poop, own }) => [cats.c1.nap, grow.lv, grow.bowl, coins, poop.list.length, own])(await data())), l = await line(), f = await p.evaluate(() => localStorage.kittycatty_test_far + localStorage.kittycatty_test_clock);
      await press(tab, id);
      const s2 = JSON.stringify((({ cats, grow, coins, poop, own }) => [cats.c1.nap, grow.lv, grow.bowl, coins, poop.list.length, own])(await data())), l2 = await line();
      ok(`${tab}「${id}」有反应：${l2}`, s !== s2 || l !== l2 || f !== await p.evaluate(() => localStorage.kittycatty_test_far + localStorage.kittycatty_test_clock));
    }
    ok(`${who}：没有报错 ${errs.slice(0, 2)}`, !errs.length);
    await c.close();
  }
  await b.close(); server.close(); console.log(bad ? `${bad} 项不合格` : '全部合格'); process.exit(+!!bad);
})();
