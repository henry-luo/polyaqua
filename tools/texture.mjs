// Decoded RGBA8 footprint, excluding mipmaps. Each embedded image is
// counted once, even when used in both the occlusion and roughness slots.
export function textureBytes(doc,data) {
  let total=0;
  for(const image of doc.images||[]) {
    const v=doc.bufferViews[image.bufferView];
    const b=Buffer.from(data.buffer,data.byteOffset+v.byteOffset,v.byteLength);
    let w,h;
    if(image.mimeType==='image/png') {
      w=b.readUInt32BE(16); h=b.readUInt32BE(20);
    } else if(image.mimeType==='image/webp') {
      const tag=b.toString('ascii',12,16);
      if(tag==='VP8X') {
        w=1+b.readUIntLE(24,3); h=1+b.readUIntLE(27,3);
      } else if(tag==='VP8L') {
        const bits=b.readUInt32LE(21);
        w=1+(bits&16383);h=1+((bits>>>14)&16383);
      } else if(tag==='VP8 ') {
        w=b.readUInt16LE(26)&16383;h=b.readUInt16LE(28)&16383;
      }
    } else if(image.mimeType==='image/jpeg') {
      for(let p=2;p+9<b.length && b[p]===255;) {
        if([192,193,194].includes(b[p+1])) {
          h=b.readUInt16BE(p+5);w=b.readUInt16BE(p+7);break;
        }
        p+=2+b.readUInt16BE(p+2);
      }
    }
    if(!w||!h) throw Error('Unknown image header '+image.mimeType);
    total+=w*h*4;
  }
  return total;
}
