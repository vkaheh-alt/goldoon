const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const S=JSON.parse(fs.readFileSync('svgs.json'));const b=await chromium.launch();const p=await b.newPage({viewport:{width:360,height:360}});
for(const [k,v] of Object.entries(S)){await p.setContent(`<html><body style="margin:0;background:transparent">${v}</body></html>`);await p.screenshot({path:`out/${k}.png`,omitBackground:true});}
await p.setViewportSize({width:1200,height:760});
await p.setContent('<body style="margin:0;background:#F4F4F1;display:grid;grid-template-columns:repeat(8,1fr);gap:6px;padding:10px">'+Object.values(S).map(s=>s.replace('width="360" height="360"','width="140" height="140"')).join('')+'</body>');
await p.screenshot({path:'sheet.png'});await b.close();})();
