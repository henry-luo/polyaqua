import {writeFileSync} from 'node:fs';
import {chrome} from './chrome.mjs';

// Compare positions at equal phases to exclude changes in playback speed.
// A reduced gait must still animate on its own at every level of detail.
const only=new Set(process.argv.slice(2));
await chrome(async(page,url)=>{
  await page.goto(url+'tools/bake.html');
  const rows=await page.evaluate(async()=>{
    const {catalog,loadModel}=await import('/src/aqua.js');
    const phases=[.32,1.55,3.05];
    const differs=(a,b)=>a.some((x,i)=>Math.abs(x-b[i])>1e-6);
    window.supports=async row=>{
      for(let l=0;l<row.levels.length;l++) {
        const model=await loadModel(row,l);
        try {
          if(!model.canSwim) return false;
          const normal=await model.sampleCycle(phases);
          model.selectClip(1);
          const reduced=await model.sampleCycle(phases);
          if(!reduced.some((frame,i)=>differs(frame,normal[i])) ||
             !reduced.some(frame=>differs(frame,reduced[0]))) return false;
        } finally {model.dispose();}
      }
      return true;
    };
    return catalog();
  });
  const counts={};
  for(const [i,row] of rows.entries()) {
    if(row.kind!=='fish'||!row.motion||(only.size&&!only.has(row.id))) continue;
    const {levels,alternateMotion,...info}=row;
    const name=row.motion==='Swim'?'Glide':'Idle';
    const candidate={...info,alternateMotion:name,levels};
    const supported=await page.evaluate(r=>window.supports(r),candidate);
    rows[i]=supported?candidate:{...info,levels};
    if(supported) counts[name]=(counts[name]||0)+1;
  }
  writeFileSync('data/models.json',JSON.stringify(rows,null,2)+'\n');
  console.log('Verified alternate motions',counts);
});
