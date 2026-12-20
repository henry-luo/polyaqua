// glTF 2.0, one binary chunk. Keep offsets relative to the start of BIN.
export function read(bytes) {
  const header=new DataView(bytes);
  if (header.getUint32(0,true)!==0x46546c67 || header.getUint32(4,true)!==2 ||
      header.getUint32(8,true)!==bytes.byteLength) throw Error('Invalid glTF header');
  const n=header.getUint32(12,true);
  return {doc:JSON.parse(new TextDecoder().decode(new Uint8Array(bytes,20,n))),
    data:new Uint8Array(bytes,n+28)};
}

export class Binary {
  constructor({doc,data}={}) {
    this.doc=doc || {asset:{version:'2.0',generator:'PolyAqua'},scene:0,scenes:[{nodes:[]}],
      nodes:[],meshes:[],materials:[],bufferViews:[],accessors:[]};
    this.blocks=data?[data]:[];
    this.length=data?.byteLength||0;
  }
  append(array,target) {
    const view={buffer:0,byteOffset:this.length,byteLength:array.byteLength,target};
    const block=new Uint8Array(array.buffer,array.byteOffset,array.byteLength);
    const pad=(-array.byteLength)&3;
    this.blocks.push(block,new Uint8Array(pad));
    this.length+=block.length+pad;
    return this.doc.bufferViews.push(view)-1;
  }
  attribute(array,width,range=false,target=34962) {
    const type=['','SCALAR','VEC2','VEC3','VEC4'][width];
    const componentType=array instanceof Float32Array?5126:array instanceof Uint32Array?5125:array instanceof Uint16Array?5123:5121;
    const a={type,count:array.length/width,componentType,bufferView:this.append(array,target||undefined)};
    if (!type || !Number.isInteger(a.count) || !a.count) throw Error('Invalid accessor');
    if (componentType===5121) a.normalized=true;
    if (range) {
      a.min=Array(width).fill(Infinity);
      a.max=Array(width).fill(-Infinity);
      for(let i=0;i<array.length;i++) {
        const k=i%width;
        a.min[k]=Math.min(a.min[k],array[i]);
        a.max[k]=Math.max(a.max[k],array[i]);
      }
      if (!a.min.every(Number.isFinite)||!a.max.every(Number.isFinite)) throw Error('Non-finite bounds');
    }
    return this.doc.accessors.push(a)-1;
  }
  bytes() {
    this.doc.buffers=[{byteLength:this.length}];
    const json=new TextEncoder().encode(JSON.stringify(this.doc));
    const n=(json.length+3)&~3;
    const out=new Uint8Array(28+n+this.length);
    const header=new DataView(out.buffer);
    [0x46546c67,2,out.length,n,0x4e4f534a].forEach((v,i)=>header.setUint32(i*4,v,true));
    out.set(json,20);
    out.fill(32,20+json.length,20+n);
    header.setUint32(20+n,this.length,true);
    header.setUint32(24+n,0x004e4942,true);
    let offset=28+n;
    for(const part of this.blocks) {out.set(part,offset); offset+=part.length;}
    return out;
  }
}
