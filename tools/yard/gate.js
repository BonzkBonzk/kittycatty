// 栅栏门和猫名牌的图（跟开头故事同一个画法：线的抖动滤镜在故事的 out.html 里）。
// 用法：node tools/yard/gate.js <out.html> → godot/art/yard/gate.png、plate.png（一庭院点 = 2.5 像素）
const { chromium } = require('playwright'), path = require('path');
(async () => {
  const b = await chromium.launch(), p = await b.newPage({ deviceScaleFactor: 1, viewport: { width: 900, height: 700 } });
  await p.goto('file://' + path.resolve(process.argv[2]) + '#nocap');
  const shot = async (name, w, h, ax, ay, sx, svg) => {
    await p.evaluate(([w, h, ax, ay, sx, svg]) => {
      document.documentElement.style.background = document.body.style.background = 'transparent';
      document.body.innerHTML = `<div id=q style="width:${w}px;height:${h}px"><svg width="${w}" height="${h}">${defs}<g transform="scale(2.5) translate(${ax} ${ay}) scale(${sx} 1)">${(0, eval)('()=>' + svg)()}</g></svg></div>`;
    }, [w, h, ax, ay, sx, svg]);
    await p.waitForTimeout(500);
    await p.locator('#q').screenshot({ path: path.join(__dirname, '../../godot/art/yard', name + '.png'), omitBackground: true });
  };
  await shot('plate', 200, 130, 40, 44, 1, `'<g filter="url(#pen)">'+st('M-16 -26 L0 -38 L16 -26',1.8)+st('M-28 -26 L28 -26 C33 -26 34 -22 34 -18 L34 -4 C34 2 31 4 27 4 L-27 4 C-32 4 -34 1 -34 -4 L-34 -18 C-34 -23 -32 -26 -28 -26Z',2.2,LN,'#efc79f')+'</g>'`);
  await shot('gate', 330, 310, 66, 115, 1.28, `'<g filter="url(#pen)">'+st('M-36 -78 L36 -78 M-36 -22 L36 -22',7,LN)+st('M-36 -78 L36 -78 M-36 -22 L36 -22',4,'#f3d6bb')+[0,1,2,3,4].map(i=>st('M'+(-35+i*14.4)+' 3 L'+(-35+i*14.4)+' -90 L'+(-29+i*14.4)+' -99 L'+(-23+i*14.4)+' -90 L'+(-23+i*14.4)+' 3Z',2,LN,'#fdeedd')).join('')+st('M-46 4 L-46 -108 L-36 -108 L-36 4Z',2.2,LN,'#dba983')+st('M36 4 L36 -108 L46 -108 L46 4Z',2.2,LN,'#dba983')+'</g>'`);
  await b.close();
})();
