// 庭院测试版的小面板。只有 play/yard-test/ 会载入，正式的庭院没有。
// 1. 存档：游戏读写 kittycatty_save 时，换成 kittycatty_test，所以碰不到正式的进度。
// 2. 时间：游戏问现在几点，回答「真实时间 + off」。只会往前快进；回到真实时间时，存档里的时间一起往回移。
// 3. 其他按钮：改好测试存档，叫游戏（godot/yard_test.gd 的 catYard）当场更新画面。只有「重来」会重新打开。
(() => {
  const REAL = 'kittycatty_save', MINE = 'kittycatty_test', CLOCK = 'kittycatty_test_clock';
  window.catTest = true;                              // 游戏看到这个才接上面板
  const P = Storage.prototype, get = P.getItem, set = P.setItem, del = P.removeItem;
  const name = k => String(k).startsWith(REAL) ? MINE + String(k).slice(REAL.length) : k;
  let shut = false;                                   // 正要重新打开：不让游戏把旧的存回去
  P.getItem = function (k) { return get.call(this, name(k)); };
  P.setItem = function (k, v) { if (!shut) set.call(this, name(k), v); };
  P.removeItem = function (k) { del.call(this, name(k)); };
  const read = k => { try { return get.call(localStorage, k); } catch (e) { return null; } };
  const write = (k, v) => { try { set.call(localStorage, k, v); } catch (e) { note('这个浏览器不让网页存东西，按钮没有用'); } };

  const Real = Date, realNow = Real.now.bind(Real);
  let off = Number(read(CLOCK)) || 0;                 // 毫秒
  window.Date = class extends Real {
    constructor(...a) { if (a.length) super(...a); else super(realNow() + off); }
    static now() { return realNow() + off; }
  };
  const setOff = ms => { off = ms; write(CLOCK, String(ms)); };

  // 歌和环境声都放在测试版自己的文件夹（新歌先只在这里）
  const ask = window.fetch.bind(window);
  window.fetch = (u, o) => ask(typeof u === 'string' ? u.replace(/^((?:bgm_|amb_|purr)\w*\.ogg)$/, '../yard-test/$1') : u, o);

  const sec = () => Math.floor(Date.now() / 1000);
  const load = () => { try { return JSON.parse(read(MINE)); } catch (e) { return null; } };
  const day = () => { const d = new Date(), z = n => String(n).padStart(2, '0'); return d.getFullYear() + '-' + z(d.getMonth() + 1) + '-' + z(d.getDate()); };

  // 下一次到 h 点（带小数）：不重新打开，看得到音乐和作息当场换
  function forward(h) {
    const d = new Date();
    d.setHours(Math.floor(h), Math.round(h % 1 * 60), 0, 0);
    if (d <= new Date()) d.setDate(d.getDate() + 1);
    setOff(d.getTime() - realNow());
    if (window.catYard) catYard('tick');
  }
  // 存档里的时间全部移 by 秒；比今天还晚的日期改成今天
  function shift(o, by, today) {
    for (const k in o) {
      const v = o[k];
      if (typeof v === 'number' && v > 1.6e9 && v < 4e9) o[k] = v + by;
      else if (typeof v === 'string' && /^\d{4}-\d\d-\d\d$/.test(v) && v > today) o[k] = today;
      else if (v && typeof v === 'object') shift(v, by, today);
    }
  }
  function edit(f, cat = '') {
    if (!window.catYard) return note('等庭院打开了再按');
    catYard('save');
    if (window.catBusy) return note('先退出铲屎再按');
    const d = load();
    if (!d || !d.cats || !Object.keys(d.cats).length) return note('这个浏览器不让网页存东西，按钮没有用');
    f(d, Object.values(d.cats)[0]);
    write(MINE, JSON.stringify(d));
    catYard('load', cat);
  }
  const real = () => edit(d => { const by = -Math.round(off / 1000); setOff(0); shift(d, by, day()); });
  // 半夜 2 点半，还可以醒 up 秒
  const night = up => edit((d, c) => {
    const h = new Date().getHours();
    if (h < 1 || h >= 4) forward(2.5);
    const t = sec(), n = c.nap || (c.nap = {});
    Object.assign(n, { up: up ? t + up : t - 1, own: false, debt: 0, shift: 0, seen: t, visit: t, touch: 0, woke: 0, met: true });
    if (n.act) n.act.id = '';
  }, up ? '' : 'sleep');
  const hide = where => {
    if (!window.catYard) return note('等庭院打开了再按');
    catYard('save');
    if (window.catBusy) return note('先退出铲屎再按');
    catYard('hide', where);
    note('它去躲了，收起面板去找它，点到就算找到');
  };
  const DO = {
    hideTree: () => hide('tree'), hideBush: () => hide('bush'),
    m: () => forward(8), a: () => forward(14), e: () => forward(18), n: () => forward(21), z: () => forward(2.5), real,
    moon: () => { if (!window.catYard) return note('等庭院打开了再按'); catYard('moon'); const h = new Date().getHours(); note(h >= 20 || h < 6 ? '换好了，看围栏上面和池塘' : '换好了，先按「晚上 9 点」才看得到'); },
    sleep: () => night(0), tired: () => night(40),
    hungry: () => edit((d, c) => { if (c.care) { c.care.full = 0; c.care.at = sec(); }
      Object.assign(d.grow, { bowl: sec() - 30 * 86400, meals: 0, meal_day: '' }); if (d.coins < 50) d.coins = 50; }),
    poop: () => edit((d, c) => { const id = Object.keys(d.cats)[0], t = sec(), box = d.own.box > 0;
      const one = (u, v, where, what, kind) => ({ cat: id, at: t - 1800, u, v, kind, hide: '', what, where });
      d.poop.list = [one(.3, .4, 'lawn', 'poop', 0)].concat(box ? [one(.3, .35, 'box', 'poop', 1), one(.7, .6, 'box', 'pee', 0)] : [one(.7, .6, 'lawn', 'poop', 2)]);
      d.poop.left = {}; d.poop.last = t; }),
    clean: () => edit(d => { d.poop.list = []; d.poop.left = {}; d.poop.last = d.poop.clean = sec(); }),
    coins: () => edit(d => { d.coins += 500; }),
    midnight: () => { if (!window.catMusic || !catMusic.touched) return note('先点一下画面，声音才放得出来'); note(catMusic.listen('bgm_midnight.ogg') ? '半夜那首，播一遍就停；再按一次马上停。本来就很小声' : '停了'); },
    skip: () => note(window.catMusic && catMusic.skip() ? '跳到最后 8 秒：等一下会淡出、安静 20 到 40 秒，只剩环境声' : '现在没有歌可以跳'),
    fresh: () => { if (!sure) { sure = true; note('再按一次就清掉（正式的不会动）'); return; }
      shut = true; for (const k of [MINE, MINE + '_bak', MINE + '_bad', CLOCK]) try { del.call(localStorage, k); } catch (e) {} location.reload(); },
  };
  for (const lv of [1, 5, 7, 10, 14, 17, 20, 50]) DO['lv' + lv] = () => edit(d => { d.grow.lv = lv; d.grow.xp = 0; if (lv === 1) d.own.box = d.own.litter = 0; });
  let sure = false;

  // 一次只看一排，面板才够矮，不会挡住猫和饭盆
  const TABS = {
    '时间': [['m', '早上 8 点'], ['a', '下午 2 点'], ['e', '傍晚 6 点'], ['n', '晚上 9 点'], ['z', '半夜 2 点半'], ['moon', '换下一种月亮'], ['real', '真实时间']],
    '猫': [['tired', '想睡了'], ['sleep', '睡着'], ['hungry', '饿了、盆空']],
    '躲猫猫': [['hideTree', '去躲起来：树后面'], ['hideBush', '去躲起来：草丛']],
    '庭院': [['poop', '放便便'], ['clean', '清干净'], ['coins', '+500 金币']],
    '等级': [1, 5, 7, 10, 14, 17, 20, 50].map(n => ['lv' + n, n + ' 级']),
    '声音': [['midnight', '试听半夜那首歌'], ['skip', '跳到歌快播完']],
    '重来': [['fresh', '清掉测试进度']],
  };
  let line, said = '', noteTill = 0;
  function note(s) { said = s; noteTill = realNow() + 5000; }
  function status() {
    const d = new Date(), h = d.getHours() + d.getMinutes() / 60;
    const part = h < 6 ? '半夜' : h < 10 ? '早上' : h < 17 ? '白天' : h < 19.5 ? '傍晚' : '晚上';
    const s = window.catMusic ? catMusic.state() : '', save = load();
    const names = { morning: '早上那首', day: '白天那首', evening: '傍晚那首', night: '晚上那首', midnight: '试听半夜那首', tiptoe: '躲猫猫那首' };
    const now = Object.keys(names).find(k => s.includes('bgm_' + k + '.'));
    const song = save && save.music === false ? '音乐关掉了' : !window.catMusic || !catMusic.touched ? '点一下画面才有声音' :
      now ? '♪ ' + names[now] : part === '半夜' ? '半夜只有蟋蟀' : catMusic.bad ? '♪ 这个时段那首' : s.includes('rest') ? '歌播完了，留白一下' : '音乐下载中';
    if (realNow() < noteTill) { line.textContent = said; return; }
    sure = false;
    line.textContent = (off ? '假装现在 ' : '真实时间 ') + part + ' ' + d.getHours() + ':' + String(d.getMinutes()).padStart(2, '0') + '　' + song;
  }
  function build() {
    const st = document.createElement('style');
    st.textContent = `#kt,#kt *{box-sizing:border-box;font-family:-apple-system,"PingFang SC","Noto Sans SC",sans-serif;-webkit-user-select:none;user-select:none}
#kt{position:fixed;inset:0;z-index:9;color:#6b4a35;pointer-events:none}
#kt>button{pointer-events:auto;position:absolute;left:10px;top:calc(68px + env(safe-area-inset-top))}
#kt button{min-height:44px;padding:0 13px;border:1.5px solid #c98f63;border-radius:14px;background:#fffaf0;color:#6b4a35;font-size:15px;touch-action:manipulation}
#kt button:active{background:#f6dcc0}
#kt .box{display:none;position:absolute;left:0;right:0;bottom:0;pointer-events:auto;background:#fdf4e3;border-top:2px solid #c98f63;border-radius:18px 18px 0 0;padding:8px 10px calc(10px + env(safe-area-inset-bottom))}
#kt.on .box{display:block}#kt.on>button{display:none}
#kt .top{display:flex;justify-content:space-between;align-items:center;gap:8px;font-size:14px;font-weight:600}
#kt .top button,#kt .tabs button{border-color:transparent;background:none}
#kt .tabs{display:flex}
#kt .tabs button{flex:1;padding:0;border-radius:0;border-bottom:3px solid transparent}
#kt .tabs button.now{border-bottom-color:#c98f63;font-weight:600}
#kt .r{display:none;gap:7px;margin-top:8px;overflow-x:auto;touch-action:pan-x;scrollbar-width:none}
#kt .r.now{display:flex}#kt .r button{flex:none}`;
    document.head.append(st);
    const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text) e.textContent = text; return e; };
    const root = el('div'); root.id = 'kt';
    const open = el('button', '', '测试'), box = el('div', 'box'), top = el('div', 'top'), close = el('button', '', '收起');
    line = el('span');
    const tabs = el('div', 'tabs');
    top.append(line, close); box.append(top, tabs);
    const rows = {};
    const turn = t => { for (const k in rows) for (const e of rows[k]) e.classList.toggle('now', k === t); };
    for (const t in TABS) {
      const tab = el('button', '', t), r = el('div', 'r');
      rows[t] = [tab, r];
      tab.onclick = () => turn(t);
      tabs.append(tab);
      for (const [id, text] of TABS[t]) { const b = el('button', '', text); b.dataset.do = id;
        b.onclick = () => { DO[id](); if (!shut) status(); }; r.append(b); }
      box.append(r);
    }
    turn('时间');
    const show = on => root.classList.toggle('on', on);
    open.onclick = () => show(true); close.onclick = () => show(false);
    root.append(open, box); document.body.append(root);
    status(); setInterval(status, 500);
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', build); else build();
})();
