import {chrome} from './chrome.mjs';
import {writeFileSync,mkdirSync} from 'node:fs';

const picks=process.argv.slice(2);
await chrome(async (page,url)=>{
  await page.goto(url+'tools/bake.html');
  const ids=await page.evaluate(async()=>{
    const {catalog,loadModel}=await import('/src/aqua.js');
    const {stage}=await import('/src/stage.js');
    const canvas=document.createElement('canvas');
    const studio=stage(canvas,1),rows=await catalog();
    let issue='';
    studio.renderer.debug.onShaderError=(gl,program,v,f)=>{
      issue=gl.getProgramInfoLog(program)+gl.getShaderInfoLog(v)+gl.getShaderInfoLog(f);
    };
    const sheet=document.createElement('canvas'),ctx=sheet.getContext('2d',{willReadFrequently:true});
    const tile=document.createElement('canvas'),tc=tile.getContext('2d');
    window.preview=async(id,full)=>{
      const row=rows.find(m=>m.id===id);
      issue='';
      studio.resize(full?780:320,full?480:200);
      sheet.width=3*canvas.width;
      sheet.height=canvas.height;
      let thumb,views;
      const results=[];
      for(const level of [0,1,2]) {
        const item=await loadModel(row,level);
        studio.show(item);
        studio.fit();
        function frame(t){
          studio.render(t);
          if(issue) throw Error(issue.slice(0,800));
          const gl=studio.renderer.getContext();
          if(gl.isContextLost()||gl.getError()) throw Error('WebGL error');
          ctx.clearRect(0,0,canvas.width,canvas.height);
          ctx.drawImage(canvas,0,0);
          return ctx.getImageData(0,0,canvas.width,canvas.height).data;
        }
        const a=frame(.17),b=frame(.46);
        let diff=0, visible=0;
        for(let i=3;i<a.length;i+=4) {
          if(a[i]>15) visible++;
          if(Math.abs(a[i]-b[i])+Math.abs(a[i-1]-b[i-1])+Math.abs(a[i-2]-b[i-2])+Math.abs(a[i-3]-b[i-3])>5) diff++;
        }
        results.push([visible,diff]);
        if (row.motion && diff===0) throw Error('No motion detected at L'+level);
        if(visible<10) throw Error('Empty render at L'+level);
        if(level===0) {
          tile.width=full?780:192; tile.height=full?480:120;
          tc.drawImage(canvas,0,0,tile.width,tile.height);
          thumb=tile.toDataURL('image/webp',full?.95:.84);
          ctx.clearRect(0,0,sheet.width,sheet.height);
          for(const [i,angle] of ['front','side','quarter'].entries()) {
            studio.fit(angle);studio.render(.46);
            ctx.drawImage(canvas,i*canvas.width,0);
          }
          views=sheet.toDataURL('image/webp',.79);
        }
      }
      return {thumb,views,results};
    };
    return rows.map(m=>m.id);
  });
  const log={};
  let failed=0;
  for(const id of (picks.length?picks:ids)) {
    try{
      const {thumb,views,results}=await page.evaluate(id=>window.preview(id,false),id);
      for(const [folder,image] of [['cards',thumb],['views',views]]) {
        mkdirSync('docs/'+folder+'/'+id.split('/')[0],{recursive:true});
        writeFileSync('docs/'+folder+'/'+id+'.webp',Buffer.from(image.split(',')[1],'base64'));
      }
      log[id]=results;
      if(Object.keys(log).length%25===0) console.log('Rendered',Object.keys(log).length);
    }catch(e) {
      console.error(id,e.message.slice(0,550));
      if(++failed>=10) break;
    }
  }
  writeFileSync('preview.log',JSON.stringify(log));
  console.log('Models checked',Object.keys(log).length,'failed',failed);
  if(failed) process.exitCode=1;
});
