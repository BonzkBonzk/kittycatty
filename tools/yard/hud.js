const {chromium}=require('playwright'),path=require('path');(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:700,height:200},deviceScaleFactor:3});
await p.goto('file://'+path.join(__dirname,'hud.html'));await p.evaluate(()=>document.fonts.ready);
for(const id of ['coin','name','feed','scoop','shop']){const r=await p.locator('#'+id).boundingBox();await p.screenshot({path:path.join(__dirname,'../../godot/art/yard/hud_'+id+'.png'),omitBackground:true,clip:{x:r.x-14,y:r.y-14,width:Math.round(r.width+28),height:Math.round(r.height+28)}})}await b.close()})()
