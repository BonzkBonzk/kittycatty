// 庭院测试版的小面板。只有 play/yard-test/ 会载入，正式的庭院没有。
// 1. 存档：游戏读写 kittycatty_save 时，换成 kittycatty_test，所以碰不到正式的进度。
// 2. 时间：游戏问现在几点，回答「真实时间 + off」。只会往前快进；回到真实时间时，存档里的时间一起往回移。
// 开头故事（story/）演在上面的一层 iframe：新的存档先演，演到最后的黑屏才开庭院；进度另外一格，演完才写进存档。
// 3. 其他按钮：改好测试存档，叫游戏（godot/yard_test.gd 的 catYard）当场更新画面。只有「重来」会重新打开。
(() => {
  const REAL = 'kittycatty_save', MINE = 'kittycatty_test', CLOCK = 'kittycatty_test_clock', STORY = 'kittycatty_test_story', BEFORE = 'kittycatty_test_before', FAR = 'kittycatty_test_far';
  const zoomOut = localStorage[FAR]; if (zoomOut) window.catFar = Number(zoomOut);           // 镜头远近选过哪一档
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
  window.fetch = (u, o) => ask(typeof u === 'string' ? u.replace(/^((?:bgm_|amb_)\w*\.ogg)$/, '../yard-test/$1') : u, o);

  const sec = () => Math.floor(Date.now() / 1000);
  const load = () => { try { return JSON.parse(read(MINE)); } catch (e) { return null; } };
  const day = () => { const d = new Date(), z = n => String(n).padStart(2, '0'); return d.getFullYear() + '-' + z(d.getMonth() + 1) + '-' + z(d.getDate()); };

  // ---- 开头故事 ----
  const drop = k => { try { del.call(localStorage, k); } catch (e) {} };
  const hasCat = () => { const d = load(); return !!(d && d.cats && Object.keys(d.cats).length); };
  const tale = () => { try { const s = JSON.parse(read(STORY)); return s && s.on ? s : null; } catch (e) { return null; } };
  const saveTale = s => { try { set.call(localStorage, STORY, JSON.stringify({ on: 1, ...s })); } catch (e) {} };   // 存不了也照演，只是关掉要重来
  let frame = null, begin = null, scene = 0, warmed = false;
  const SEND = 15, LAST = 19;                         // 故事的第几幕：送它走、最后一幕（跟 story/index.html 一样）
  // 演完故事（或跳过）的新存档：送 100、买洗澡盆 50；木箱在故事里搬到的地方。原本有的进度先收起来，不会不见
  // 先暂时养着，还没有名字：foster = 1，庭院里写「小猫」，围栏上没有名牌（正式领养才取名）
  function newSave() {
    if (hasCat()) write(BEFORE, read(MINE));
    write(MINE, JSON.stringify({ coins: 50, own: { box: 0, litter: 0, bath: 1 }, story: { name: '', foster: 1 }, yard: { moved: { 'chest#1': [1602, 446] } } }));
    drop(STORY);
  }
  // 手指点故事的时候，顺便让庭院的声音也算「点过了」，进庭院不用再点一次才有歌
  function wake() {
    const A = window.AudioContext || window.webkitAudioContext;
    try { if (!window.catAC && A) window.catAC = new A(); if (window.catAC && catAC.state !== 'running') catAC.resume().catch(() => {}); } catch (e) {}
  }
  // 刘海、底下那条、主画面打开时系统弄糊的那一段
  function edges() {
    const e = document.createElement('div');
    e.style.cssText = 'position:fixed;visibility:hidden;padding:env(safe-area-inset-top) 0 env(safe-area-inset-bottom)';
    document.body.append(e);
    const c = getComputedStyle(e), m = [parseFloat(c.paddingTop) || 0, parseFloat(c.paddingBottom) || 0];
    e.remove();
    return [m[0] + (navigator.standalone ? 40 : 0) + 6, m[1]];
  }
  window.catStory = {
    load: () => tale() || {}, touch: wake, edges,
    save: s => { saveTale(s || { at: 0 }); scene = s ? s.at : 0;
      if (scene >= SEND && !warmed) { warmed = true; for (const u of ['../index.wasm', '../yard-test/index.pck']) ask(u).then(r => r.arrayBuffer()).catch(() => {}); } },   // 快演完了，先下载庭院
    end: () => { newSave(); start(true); },
  };
  // 开庭院。cover = 故事最后的黑屏先盖着，庭院画好了才淡出
  function start(cover) {
    const f = begin, old = frame; begin = frame = null;
    if (!f) return;
    if (!cover && old) old.remove();
    f();
    if (!cover) return;
    let n = 0;
    const t = setInterval(() => {
      const bad = document.getElementById('status-notice');
      if (window.catYard ? ++n < 5 : !(bad && getComputedStyle(bad).display === 'block' && bad.textContent)) return;
      clearInterval(t);
      old.style.pointerEvents = 'none'; old.style.transition = 'opacity 1.3s'; old.style.opacity = 0;
      setTimeout(() => old.remove(), 1500);
    }, 200);
  }
  window.catBoot = f => {
    begin = f;
    if (!tale() && (hasCat() || (load() || {}).story)) return start(false);          // 有 story = 故事演完了，只是庭院还没下载好就关掉：不用再演一次
    if (navigator.standalone) { document.documentElement.style.setProperty('--blur', '40px'); document.documentElement.style.minHeight = document.body.style.minHeight = '100vh'; }
    frame = document.createElement('iframe');
    frame.src = '../yard-test/story/index.html'; frame.title = '开头故事'; frame.allow = 'autoplay';
    frame.style.cssText = 'position:fixed;left:0;top:0;width:100%;height:' + (navigator.standalone ? '100vh' : '100%') + ';border:0;z-index:8;background:#fffaf0';
    document.body.append(frame);
  };
  // 在庭院里按：先存好庭院，再重新打开到故事
  function toStory(s) {
    if (window.catYard) { catYard('save'); if (window.catBusy) return note('先退出铲屎再按'); }
    saveTale(s); shut = true; location.reload();
  }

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
    const c = Object.values(d.cats)[0];
    f(d, c);
    if (c.age === 'kitten' && c.care) c.care.came = NEVER;
    write(MINE, JSON.stringify(d));
    catYard('load', cat);
    return true;
  }
  // 游戏里小猫第 7 天会长成中猫。测试版的时间一直往前跳，很快就超过 7 天，换成小猫马上又变回去；所以这里不让它长大，要中猫就按「换成中猫」
  const NEVER = '9999-12-31';
  const age = () => { const d = load(), c = d && d.cats && Object.values(d.cats)[0]; return c && c.age === 'kitten' ? 'kitten' : 'adult'; };
  const stay = () => { const d = load(), c = d && d.cats && Object.values(d.cats)[0]; if (c && c.age === 'kitten' && !(c.care && c.care.came === NEVER)) edit(() => {}); };
  // 猫在画面外的话，按了也看不到，要讲一声
  const away = () => { catYard('where'); const [x] = String(window.catAt).split(',').map(Number); return x < 20 || x > innerWidth - 20 ? '。它在画面外，往' + (x < 20 ? '左' : '右') + '边找它' : ''; };
  function become(to) {
    const name = to === 'kitten' ? '小猫' : '中猫', had = age();
    if (!edit((d, c) => { c.age = to; })) return;
    setTimeout(() => {                                  // 等画面换好，看存档是不是真的换了才说
      catYard('save');
      note(age() !== to ? '没换成，请截图告诉我' : (had === to ? '现在已经是' : '换好了，现在是') + name + away());
    }, 400);
  }
  const goneFor = n => { if (!window.catYard) return note('等庭院打开了再按'); stay(); setOff(off + n * 86400e3); catYard('tick'); note(`过了 ${n} 天，收起面板看它留下了什么`); };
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
  const look = i => { if (!window.catYard) return note('等庭院打开了再按'); write(FAR, String(i)); catYard('far', String(i)); };
  const DO = {
    story: () => { const w = frame && frame.contentWindow; if (w && w.catAgain) w.catAgain(); else toStory({ at: 0 }); },
    ten: () => { const w = frame && frame.contentWindow; if (w && w.catJump) w.catJump(9); else toStory({ at: SEND, v: 2, think: 9 }); },
    play: () => { if (!begin) return note('已经在庭院里了');
      if (hasCat()) drop(STORY); else newSave();
      wake(); start(false); },
    far0: () => look(0), far1: () => look(1), far2: () => look(2),
    back: () => { const s = read(BEFORE); if (!s) return note('没有收起来的进度');
      if (window.catYard) { catYard('save'); if (window.catBusy) return note('先退出铲屎再按'); }
      const now = hasCat() ? read(MINE) : ''; write(MINE, s); if (now) write(BEFORE, now); else drop(BEFORE); drop(STORY); shut = true; location.reload(); },
    hideTree: () => hide('tree'), hideBush: () => hide('bush'),
    m: () => { stay(); forward(8); }, a: () => { stay(); forward(14); }, e: () => { stay(); forward(18); }, n: () => { stay(); forward(21); }, z: () => { stay(); forward(2.5); }, real,
    moon: () => { if (!window.catYard) return note('等庭院打开了再按'); catYard('moon'); const h = new Date().getHours(); note(h >= 20 || h < 6 ? '换好了，看围栏上面和池塘' : '换好了，先按「晚上 9 点」才看得到'); },
    // 你不在的时候：时间往前跳几天，回来看猫留下什么（godot/yard_traces.gd）
    gone1: () => goneFor(1), gone5: () => goneFor(5),
    kitten: () => become('kitten'), adult: () => become('adult'),
    sleep: () => { if (night(0)) setTimeout(() => note('它睡着了' + away()), 400); }, tired: () => { if (night(40)) setTimeout(() => note('大约 40 秒后它就想睡了' + away()), 400); },
    hungry: () => edit((d, c) => { if (c.care) { c.care.full = 0; c.care.at = sec(); }
      Object.assign(d.grow, { bowl: sec() - 30 * 86400, meals: 0, meal_day: '' }); if (d.coins < 50) d.coins = 50; }) && note('它饿了，饭盆空了，点饭盆加猫粮'),
    // 剪指甲：只有小猫的图，中猫会先换成小猫；熟到第 2 档（好感 50）才肯；没有 nail_log 那一格 = 该剪了
    nailsNow: () => { if (nails(50)) { catYard('nails'); note('收起面板就能剪，点猫旁边的空地退出'); } },
    nailsLong: () => { if (nails(50)) note('指甲长了，点它推近，旁边会冒出小指甲剪'); },
    nailsNo: () => { if (nails(5)) note('指甲长了，可是还不熟：点小指甲剪，看它怎样'); },
    // 木头猫：只有小猫的图，中猫会先换成小猫
    statue: () => { if (age() !== 'kitten' && !edit((d, c) => { c.age = 'kitten'; })) return; if (!window.catYard) return note('等庭院打开了再按'); window.catDid = null; setTimeout(() => { catYard('statue'); setTimeout(() => note(window.catDid ? '它来找你了，收起面板，点「一起玩」' : '它现在走不过来，滑到大树附近再按一次'), 1300); }, 300); },
    poop: () => edit((d, c) => { const id = Object.keys(d.cats)[0], t = sec(), box = d.own.box > 0;
      const one = (u, v, where, what, kind) => ({ cat: id, at: t - 1800, u, v, kind, hide: '', what, where });
      d.poop.list = [one(.3, .4, 'lawn', 'poop', 0)].concat(box ? [one(.3, .35, 'box', 'poop', 1), one(.7, .6, 'box', 'pee', 0)] : [one(.7, .6, 'lawn', 'poop', 2)]);
      d.poop.left = {}; d.poop.last = t; }),
    clean: () => edit(d => { d.poop.list = []; d.poop.left = {}; d.poop.last = d.poop.clean = sec(); }),
    // 小纸条的五件小事：庭院里马上冒出来；猫来凑热闹的三种
    jLeaves: () => job('leaves'), jTwigs: () => job('twigs'), jYarn: () => job('lost_yarn'), jPond: () => job('pond'), jFence: () => job('fence'),
    vWatch: () => visit('watch', '坐在旁边看'), vMeow: () => visit('meow', '过来喵一声'), vRun: () => visit('run', '跑进来捣乱'),
    // 庭院自己发生的小事件（godot/yard_moment.gd），只看不用做
    oLeaf: () => moment('leaf', '一片叶子要掉在它头上了'), oWind: () => moment('wind', '起风了，看它追落叶'), oYarn: () => moment('yarn', '毛线球滚过来了'),
    // 每天的信：把上次拿信的日子往前推，今天就又有一封。连按 7 次、每次都拿，就集满一张卡
    mail: () => { if (letter(1)) note('收起面板，信要飘进来了'); }, mailMiss: () => { if (letter(3)) note('当作漏了两天，收起面板，信飘进来后点开'); },
    coins: () => edit(d => { d.coins += 500; }),
    // 杂草：八块照这个先后开（等级、价钱跟 godot/game/grow_table.gd 的 LAND 一样）
    weedAll: () => weeds([], '两边长满杂草了，中间留着。往左滑，点杂草就能铲'),
    weedNext: () => { const d = load(), have = d && d.yard && d.yard.land; if (!Array.isArray(have) || have.length >= 8) return note('整个庭院都开了，先按「长满杂草」'); weeds(LAND.slice(0, have.length + 1).map(x => x[0]), '帮你开好一块了'); },
    weedNone: () => weeds(LAND.map(x => x[0]), '整个庭院都开了'),
    skip: () => note(window.catMusic && catMusic.skip() ? '跳到最后 8 秒：等一下会淡出，只剩环境声 20 到 40 秒（半夜 40 到 60 秒）' : '现在没有歌可以跳'),
    fresh: () => { if (!sure) { sure = true; note('再按一次就清掉（正式的不会动）'); return; }
      shut = true; for (const k of [MINE, MINE + '_bak', MINE + '_bad', CLOCK, STORY, BEFORE]) try { del.call(localStorage, k); } catch (e) {} location.reload(); },
  };
  for (const lv of [1, 5, 7, 10, 14, 17, 20, 50]) DO['lv' + lv] = () => edit(d => { d.grow.lv = lv; d.grow.xp = 0; if (lv === 1) d.own.box = d.own.litter = 0; });
  const LAND = [['left1a', 7, 100], ['left1b', 18, 200], ['left2a', 27, 300], ['left2b', 36, 400], ['right1a', 45, 500], ['right1b', 54, 600], ['right2a', 63, 700], ['right2b', 72, 800]];
  // 开好 land 这几块；下一块要的等级和金币也给够，按了就能铲
  function weeds(land, say) {
    if (!edit(d => {
      d.yard = d.yard || {}; d.yard.land = land; d.yard.weeds = {};
      const next = LAND.find(x => !land.includes(x[0]));
      if (next) { if (!(d.grow.lv >= next[1])) { d.grow.lv = next[1]; d.grow.xp = 0; } if (d.coins < next[2]) d.coins = next[2]; say += `。下一块要 ${next[1]} 级、${next[2]} 金币，都给你了`; }
    })) return;
    note(say);
  }
  function nails(love) {
    return edit((d, c) => { const id = Object.keys(d.cats)[0]; if (d.nail_log) delete d.nail_log[id]; c.age = 'kitten'; c.love = love; if (c.care) c.care.tier = love > 40 ? 2 : 0; });
  }
  function job(id) {
    if (!window.catYard) return note('等庭院打开了再按');
    catYard('save');
    if (window.catBusy) return note('先退出铲屎再按');
    window.catDid = null; catYard('job', id);
    setTimeout(() => note(window.catDid ? '冒出来了，收起面板，点旁边的叹号就能做' : id === 'pond' ? '池塘那块还没铲开，先按「杂草」里的「全部铲开」' : '现在没有空的草地放'), 2200);
  }
  function visit(kind, say) {
    if (!window.catYard) return note('等庭院打开了再按');
    catYard('visit', kind);
    note(window.catDid ? '它要' + say + '了，收起面板看看' : '记住了：下次开始做小事，它就会' + say);
  }
  function moment(kind, say) {
    if (!window.catYard) return note('等庭院打开了再按');
    catYard('save');
    if (window.catBusy) return note('先退出铲屎再按');
    window.catDid = null; catYard('moment', kind);
    setTimeout(() => note(window.catDid ? say + '，收起面板看看' : '这里不够空，滑到空一点的草地再按'), 800);
  }
  function letter(ago) {
    const d = new Date(Date.now() - ago * 86400e3), z = n => String(n).padStart(2, '0'), day = d.getFullYear() + '-' + z(d.getMonth() + 1) + '-' + z(d.getDate());
    return edit(s => { const l = s.grow.login = s.grow.login || {}; if (l.n > 0) l.date = day; else l.date = ''; l.flip = ''; s.mail_from = ''; if (!(s.teach || []).includes('cat')) s.teach = ['slide', 'scoop', 'cat', 'pet']; });
  }
  let sure = false;

  // 一次只看一排，面板才够矮，不会挡住猫和饭盆
  const TABS = {
    '故事': [['story', '从故事开始'], ['ten', '不理它第十次'], ['play', '直接开始玩'], ['back', '换回之前的进度']],
    '时间': [['m', '早上 8 点'], ['a', '下午 2 点'], ['e', '傍晚 6 点'], ['n', '晚上 9 点'], ['z', '半夜 2 点半'], ['moon', '换下一种月亮'], ['real', '真实时间'], ['gone1', '隔一天回来'], ['gone5', '隔五天回来']],
    '镜头': [['far0', '以前的'], ['far1', '远一点'], ['far2', '再远一点']],
    '猫': [['kitten', '换成小猫'], ['adult', '换成中猫'], ['nailsNow', '马上剪指甲'], ['nailsLong', '指甲长了'], ['nailsNo', '指甲长了、还不熟'], ['statue', '来找你玩木头猫'], ['tired', '想睡了'], ['sleep', '睡着'], ['hungry', '饿了、盆空']],
    '躲躲': [['hideTree', '去躲起来：树后面'], ['hideBush', '去躲起来：草丛']],
    '庭院': [['poop', '放便便'], ['clean', '清干净'], ['coins', '+500 金币']],
    '小事': [['jLeaves', '扫落叶'], ['jTwigs', '捡小树枝'], ['jYarn', '找毛线球'], ['jPond', '擦池塘边'], ['jFence', '扶正栅栏'], ['vWatch', '猫坐着看'], ['vMeow', '猫来喵一声'], ['vRun', '猫跑进来']],
    '信': [['mail', '再来一封信'], ['mailMiss', '漏了两天']],
    '小事件': [['oLeaf', '头顶叶子'], ['oWind', '起风追落叶'], ['oYarn', '毛线球滚过来']],
    '杂草': [['weedAll', '长满杂草'], ['weedNext', '帮我开一块'], ['weedNone', '全部铲开']],
    '等级': [1, 5, 7, 10, 14, 17, 20, 50].map(n => ['lv' + n, n + ' 级']),
    '声音': [['skip', '跳到歌快播完']],
    '重来': [['fresh', '清掉测试进度']],
  };
  let line, said = '', noteTill = 0;
  function note(s) { said = s; noteTill = realNow() + 5000; }
  function status() {
    const d = new Date(), h = d.getHours() + d.getMinutes() / 60;
    const part = h < 6 ? '半夜' : h < 10 ? '早上' : h < 17 ? '白天' : h < 19.5 ? '傍晚' : '晚上';
    const s = window.catMusic ? catMusic.state() : '', save = load();
    const names = { morning: '早上那首', day: '白天那首', evening: '傍晚那首', night: '晚上那首', midnight: '半夜那首', tiptoe: '躲猫猫那首', statue: '木头猫那首' };
    const now = Object.keys(names).find(k => s.includes('bgm_' + k + '.'));
    const song = save && save.music === false ? '音乐关掉了' : !window.catMusic || !catMusic.touched ? '点一下画面才有声音' :
      now ? '♪ ' + names[now] : catMusic.bad ? '♪ 这个时段那首' : s.includes('rest') ? '歌播完了，只剩环境声' : '音乐下载中';
    if (realNow() < noteTill) { line.textContent = said; return; }
    sure = false;
    if (frame) { line.textContent = '开头故事　第 ' + (scene + 1) + ' 幕，共 ' + (LAST + 1) + ' 幕'; return; }
    line.textContent = (off ? '假装现在 ' : '真实时间 ') + part + ' ' + d.getHours() + ':' + String(d.getMinutes()).padStart(2, '0') + '　' + song;
  }
  function build() {
    const st = document.createElement('style');
    st.textContent = `#kt,#kt *{box-sizing:border-box;font-family:-apple-system,"PingFang SC","Noto Sans SC",sans-serif;-webkit-user-select:none;user-select:none}
#kt{position:fixed;inset:0;z-index:9;color:#6b4a35;pointer-events:none}
#kt>button{pointer-events:auto;position:absolute;left:10px;top:calc(68px + env(safe-area-inset-top) + var(--blur,0px))}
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
    turn('故事');
    const show = on => root.classList.toggle('on', on);
    open.onclick = () => show(true); close.onclick = () => show(false);
    root.append(open, box); document.body.append(root);
    status(); setInterval(status, 500);
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', build); else build();
})();
