// art.py 用的：把每张 html 截成透明 PNG
const {chromium}=require('playwright'),dir=process.argv[2];(async()=>{const b=await chromium.launch();
for(const [id,w,h,k] of require(dir+'/jobs.json')){const p=await b.newPage({viewport:{width:w,height:h},deviceScaleFactor:k});await p.goto('file://'+dir+'/'+id+'.html');await p.screenshot({path:dir+'/'+id+'.png',omitBackground:true});await p.close()}await b.close()})()
