// Animation cels, Aseprite reader/writer and RGBA PNG serializer. Node 22+, zero dependencies.
'use strict'
const fs = require('node:fs'), z = require('node:zlib')
const {round:R,min,max}=Math
function color(c) {
  if(typeof c==='number')return c>>>0
  if(!c)return 0
  let hex=c.replace(/^#/,'')
  if(hex.length===3) hex=hex.split('').map(x=>x+x).join('')
  if(!/^[0-9a-f]{6}([0-9a-f]{2})?$/i.test(hex))throw Error('Invalid color '+c)
  return Number.parseInt(hex.length===6?hex+'ff':hex,16)>>>0
}
function over(a,b) {
  let aa=(a&255)/255, ab=(b&255)/255
  if(!aa)return b
  if(aa===1||!ab)return a
  let w=ab*(1-aa), ao=aa+w
  let v=R(ao*255)
  for(const shift of [24,16,8])v|=R((((a>>>shift)&255)*aa+((b>>>shift)&255)*w)/ao)<<shift
  return v>>>0
}
class Cel {
  constructor(x0=0,y0=0,w=15,h=16) {
    this.x0=x0;this.y0=y0;this.w=w;this.h=h;this.data=new Uint32Array(w*h)
    this.x1=x0+w;this.y1=y0+h;this.box=[this.x1,this.y1,x0-1,y0-1];this.lost=0
  }
  get(x,y){return (x<this.x0||y<this.y0||x>=this.x1||y>=this.y1)?0:this.data[(y-this.y0)*this.w+x-this.x0]}
  px(x,y,c) {
    x=R(x);y=R(y);c=color(c)
    if(!Number.isFinite(x+y))throw Error('Invalid pixel coordinates '+[x,y])
    if(x<this.x0||y<this.y0||x>=this.x1||y>=this.y1){if(c&255)this.lost++;return this}
    let a=this.box
    a[0]=min(x,a[0]);a[1]=min(y,a[1]);a[2]=max(x,a[2]);a[3]=max(y,a[3])
    this.data[(y-this.y0)*this.w+x-this.x0]=c
    return this
  }
  rect(x,y,w,h,c){
    c=color(c)
    for(let j=0;j<R(h);j++)for(let i=0;i<R(w);i++)this.px(x+i,y+j,c)
    return this
  }
  line(x,y,u,v,c,width=1) {
    x=R(x);y=R(y);u=R(u);v=R(v);c=color(c)
    const dx=Math.abs(u-x),dy=-Math.abs(v-y),sx=u>x?1:-1,sy=v>y?1:-1,r=Math.floor((width-1)/2)
    if(!Number.isFinite(dx+dy))throw Error('Invalid endpoint')
    let err=dx+dy
    for(;;){
      if(width>1)this.rect(x-r,y-r,width,width,c);else this.px(x,y,c)
      if(x===u&&y===v)break
      let e2=2*err
      if(e2>=dy){err+=dy;x+=sx}
      if(e2<=dx){err+=dx;y+=sy}
    }
    return this
  }
  poly(points,c){
    const ys=points.map(a=>R(a[1]));c=color(c)
    for(let y=min(...ys);y<=max(...ys);y++){
      let xs=[]
      points.forEach(([x1,y1],i)=>{
        const [x2,y2]=points[(i+1)%points.length]
        if((y1<=y&&y<y2)||(y2<=y&&y<y1))xs.push(x1+(x2-x1)*(y-y1)/(y2-y1))
      })
      xs.sort((a,b)=>a-b)
      for(let k=0;k+1<xs.length;k+=2)this.line(xs[k],y,xs[k+1],y,c)
    }
    points.forEach((a,i)=>this.line(...a,...points[(i+1)%points.length],c))
    return this
  }
  circle(x,y,r,c,fill=true){
    let a=R(r);c=color(c)
    for(let j=-a;j<=a;j++)for(let i=-a;i<=a;i++){
      let d=Math.hypot(i,j)
      if(d<=r+0.36&&(fill||d>r-0.66))this.px(x+i,y+j,c)
    }
    return this
  }
  stamp(x,y,rows,palette,s=1){
    rows.forEach((row,j)=>[...row].forEach((code,i)=>{
      if(code==='.'||code===' ')return
      if(!palette[code])throw Error('Missing swatch '+code+' for '+row)
      this.rect(x+i*s,y+j*s,s,s,palette[code])
    }))
    return this
  }
  each(cb){
    const [l,t,r,b]=this.box
    for(let y=t;y<=b;y++)for(let x=l;x<=r;x++){
      const c=this.get(x,y)
      if(c&255)cb(x,y,c)
    }
  }
  paste(src,dx=0,dy=0,s=1) {
    src.each((x,y,c)=>{
      const u=x*s+dx,v=y*s+dy
      if((c&255)===255)this.rect(u,v,s,s,c)
      else for(let j=0;j<s;j++)for(let i=0;i<s;i++)this.px(u+i,v+j,over(c,this.get(u+i,v+j)))
    })
    return this
  }
  get empty(){return this.box[2]<this.box[0]}
  raw(x=this.x0,y=this.y0,w=this.w,h=this.h,filter=false){
    let pixels=Buffer.alloc(w*h*4+(filter?h:0)),p=0
    for(let j=0;j<h;j++){
      if(filter)p++
      for(let i=0;i<w;i++,p+=4)pixels.writeUInt32BE(this.get(x+i,y+j),p)
    }
    return pixels
  }
  png(){
    const word=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
    const block=(tag,data)=>{const chunk=Buffer.concat([Buffer.from(tag),data]);return Buffer.concat([word(data.length),chunk,word(z.crc32(chunk))])}
    const hdr=Buffer.concat([word(this.w),word(this.h),Buffer.from([8,6,0,0,0])])
    return Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),block('IHDR',hdr),block('IDAT',z.deflateSync(this.raw(this.x0,this.y0,this.w,this.h,true))),block('IEND',Buffer.alloc(0))])
  }
  save(file){fs.writeFileSync(file,this.png())}
}
function readAse(file){
  let b=fs.readFileSync(file)
  if(b.readUInt16LE(4)!==0xA5E0||b.readUInt16LE(12)!==32)throw Error('Need native RGBA Aseprite: '+file)
  let w=b.readUInt16LE(8),h=b.readUInt16LE(10),layers=[],frames=[],tags=[]
  const string=p=>b.subarray(p+2,p+2+b.readUInt16LE(p)).toString()
  for(let o=128;o<b.length;o+=b.readUInt32LE(o)){
    if(b.readUInt16LE(o+4)!==0xF1FA)throw Error('Invalid frame '+o)
    let frame={duration:b.readUInt16LE(o+8),cels:[]}
    frames.push(frame)
    for(let start=o+16;start<o+b.readUInt32LE(o);start+=b.readUInt32LE(start)){
      let p=start+6,t=b.readUInt16LE(start+4)
      if(t===0x2004)layers.push({name:string(p+16),visible:!!(b.readUInt16LE(p)&1),opacity:b[p+12]})
      if(t===0x2018){
        let cur=p+10
        for(let i=0;i<b.readUInt16LE(p);i++){
          const name=string(cur+17)
          tags.push({from:b.readUInt16LE(cur),to:b.readUInt16LE(cur+2),name})
          cur+=19+Buffer.byteLength(name)
        }
      }
      if(t!==0x2005)continue
      const id=b.readUInt16LE(p),x=b.readInt16LE(p+2),y=b.readInt16LE(p+4),kind=b.readUInt16LE(p+7)
      if(kind===1){frame.cels[id]=frames[b.readUInt16LE(p+16)].cels[id];continue}
      const ww=b.readUInt16LE(p+16),hh=b.readUInt16LE(p+18),dst=new Cel(0,0,w,h)
      let data=b.subarray(p+20,start+b.readUInt32LE(start))
      if(kind===2)data=z.inflateSync(data)
      if(data.length!==ww*hh*4)throw Error('Invalid pixel payload')
      for(let j=0;j<hh;j++)for(let i=0;i<ww;i++){
        let rgba=data.readUInt32BE(4*(j*ww+i))
        if(rgba&255)dst.px(x+i,y+j,rgba)
      }
      frame.cels[id]=dst
    }
  }
  return {w,h,layers,frames,tags}
}
const B=Buffer.alloc, cat=Buffer.concat
function str(value){let s=Buffer.from(value),n=B(2);n.writeUInt16LE(s.length);return cat([n,s])}
function chunk(t,body){let b=B(6);b.writeUInt32LE(body.length+6);b.writeUInt16LE(t,4);return cat([b,body])}
function saveAse(file,{w,h,layers,frames,tags}) {
  const b=B(128)
  b.writeUInt16LE(0xa5e0,4);b.writeUInt16LE(frames.length,6);b.writeUInt16LE(w,8);b.writeUInt16LE(h,10);b.writeUInt16LE(32,12)
  b.writeUInt32LE(1,14);b.writeUInt16LE(100,18);b[34]=1;b[35]=1;b.writeUInt16LE(1,40);b.writeUInt16LE(1,42)
  const result=[b],cached=layers.map(()=>new Map())
  frames.forEach(({duration,cels},i)=>{
    let chunks=[]
    if(i===0){
      const prof=B(16);prof.writeUInt16LE(1)
      chunks.push(chunk(0x2007,prof))
      layers.forEach(l=>{
        let head=B(16);head.writeUInt16LE(l.visible===false?0:1);head[12]=255
        chunks.push(chunk(0x2004,cat([head,str(l.name)])))
      })
      const hdr=B(10);hdr.writeUInt16LE(tags.length)
      chunks.push(chunk(0x2018,cat([hdr,...tags.map(tag=>{
        let info=B(17)
        info.writeUInt16LE(tag.from);info.writeUInt16LE(tag.to,2);info.writeUInt16LE(tag.loop?0:1,5)
        info[13]=86;info[14]=181;info[15]=167
        return cat([info,str(tag.name)])
      })])))
    }
    cels.forEach((cel,j)=>{
      if(!cel||cel.empty)return
      let [x,y,r,d]=cel.box,cw=r-x+1,ch=d-y+1
      let head=B(16)
      head.writeUInt16LE(j);head.writeInt16LE(x-cel.x0,2);head.writeInt16LE(y-cel.y0,4);head[6]=255
      const buf=cel.raw(x,y,cw,ch),key=[x,y,cw,ch,buf.toString('base64')].join('/')
      if(cached[j].has(key)){
        head.writeUInt16LE(1,7)
        const idx=B(2);idx.writeUInt16LE(cached[j].get(key))
        chunks.push(chunk(0x2005,cat([head,idx])))
      }else{
        head.writeUInt16LE(2,7);cached[j].set(key,i)
        const extent=B(4);extent.writeUInt16LE(cw);extent.writeUInt16LE(ch,2)
        chunks.push(chunk(0x2005,cat([head,extent,z.deflateSync(buf)])))
      }
    })
    let fh=B(16),body=cat(chunks)
    fh.writeUInt32LE(16+body.length);fh.writeUInt16LE(0xf1fa,4);fh.writeUInt16LE(chunks.length,6)
    fh.writeUInt16LE(duration,8);fh.writeUInt32LE(chunks.length,12)
    result.push(fh,body)
  })
  const out=cat(result);out.writeUInt32LE(out.length);fs.writeFileSync(file,out)
}
module.exports={Cel,readAse,saveAse,color,over}
