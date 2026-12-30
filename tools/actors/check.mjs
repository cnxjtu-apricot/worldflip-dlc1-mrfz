import {readAse,Cel} from './cel.js'
import * as fs from 'node:fs'
import * as path from 'node:path'
import assert from 'node:assert/strict'
import zlib from 'node:zlib'
import {fileURLToPath} from 'node:url'
const dir=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'../../content/角色素材')
function png(file){
  const data=fs.readFileSync(file)
  assert.equal(data.subarray(0,8).toString('hex'),'89504e470d0a1a0a')
  const w=data.readUInt32BE(16),h=data.readUInt32BE(20)
  assert.equal(data[24],8);assert.equal(data[25],6)
  let def=[]
  for(let i=8;i<data.length;){
    const end=i+8+data.readUInt32BE(i)
    assert.equal(data.readUInt32BE(end),zlib.crc32(data.subarray(i+4,end)))
    if(data.subarray(i+4,i+8).toString()==='IDAT')def.push(data.subarray(i+8,end))
    i=end+4
  }
  let buf=zlib.inflateSync(Buffer.concat(def)),stride=4*w
  assert.equal(buf.length,h*(stride+1))
  let pixels=Buffer.alloc(stride*h)
  for(let row=0;row<h;row++){
    const k=row*(stride+1),predictor=buf[k]
    if(!predictor){buf.copy(pixels,row*stride,k+1,k+stride+1);continue}
    for(let col=0;col<stride;col++){
      const i=row*stride+col,a=col>=4?pixels[i-4]:0,b=row?pixels[i-stride]:0,c=row&&col>=4?pixels[i-stride-4]:0
      const p=a+b-c,pa=Math.abs(p-a),pb=Math.abs(p-b),pc=Math.abs(p-c)
      pixels[i]=buf[k+col+1]+[0,a,b,Math.floor((a+b)/2),pa<=pb&&pa<=pc?a:pb<=pc?b:c][predictor]
    }
  }
  return {w,h,pixels,at(x,y){return pixels.readUInt32BE(4*(y*w+x))}}
}
const roster=JSON.parse(fs.readFileSync(path.join(dir,'index.json')))
const entries=roster.filter(o=>o.sets)
assert.equal(new Set(roster.map(o=>o.id)).size,roster.length)
assert.equal(new Set(roster.map(o=>o.code)).size,roster.length)
assert.equal(new Set(roster.map(o=>o.dir)).size,roster.length)
assert.equal(fs.readdirSync(dir,{withFileTypes:true}).filter(d=>d.isDirectory()).length,roster.length)
assert.equal(fs.readFileSync(path.join(dir,'index.js'),'utf8').trim(),'window.ART = '+JSON.stringify(roster)+';')
for(const o of roster){
  assert.equal(o.id.split('_')[1],o.code)
  assert.equal(o.dir,o.name+'_'+o.code)
  const files=['small','large'].flatMap(k=>Object.values(o.files[k]))
  if(o.sets)files.push(o.files.cutin)
  const onDisk=fs.readdirSync(path.join(dir,o.dir)).filter(f=>/\.(png|json|aseprite)$/i.test(f))
  assert.deepEqual(files.sort(),onDisk.map(f=>o.dir+'/'+f).sort(),o.name+' 未索引文件')
  for(const res of ['small','large']){
    const raw=png(path.join(dir,o.files[res].front)),f=readAse(path.join(dir,o.files[res].source))
    const dims=res==='small'?[15,16]:[31,32]
    assert.deepEqual([raw.w,raw.h],dims)
    assert.deepEqual([f.w,f.h],dims)
    const flat=new Cel(0,0,f.w,f.h)
    f.frames[0].cels.forEach((c,i)=>{if(f.layers[i].visible&&f.layers[i].name!=='投影')flat.paste(c)})
    assert(!flat.empty)
    for(let y=0;y<f.h;y++)for(let x=0;x<f.w;x++){
      const a=flat.get(x,y),b=raw.at(x,y)
      if((a&255)||(b&255))assert.equal(a,b,o.name+' '+res+' 正面稿不匹配')
    }
  }
}
const portraits=new Set()
let fields=0
let n=0,t=0,sh=0,ase=0,linked=0
for(const entry of entries){
 const folder=path.join(dir,entry.dir)
 if(!process.argv.includes('--sprites')){
   const cut=png(path.join(folder,'cutin.png'))
   assert((cut.w===1536&&cut.h===1024)||(cut.w===768&&cut.h===512),entry.name+' portrait size')
   let visible=0,clear=0
   for(let i=3;i<cut.pixels.length;i+=4){
     if(cut.pixels[i]===0)clear++
     if(cut.pixels[i]>200)visible++
   }
   assert(clear>.07*cut.w*cut.h&&visible>.08*cut.w*cut.h,entry.name+' portrait coverage '+[clear,visible])
   portraits.add(zlib.crc32(cut.pixels))
 }
 for(const res of ['small','large']){
   const prefix=path.join(folder,res)
   const meta=JSON.parse(fs.readFileSync(prefix+'.json'))
   const clips=entry.sets[res],count=meta.count,rows=Math.ceil(count/8)
   t+=clips.length;n+=count
   assert.deepEqual(meta.clips,clips);assert.equal(meta.anchors.length,count)
   const v=res==='small'?1:2
   if(entry.name==='伊芙利特'){
     const d=meta.field,f=readAse(prefix+'_field.aseprite'),p=png(prefix+'_field.png')
     fields++
     assert.deepEqual(entry.fields[res],d)
     assert.equal(d.sheet,res+'_field')
     assert.deepEqual(d.frameSize,[80*v,32*v]);assert.deepEqual(d.range,[5,1])
     assert.deepEqual(d.centers,[8,24,40,56,72].map(x=>[x*v,22*v]))
     assert.equal(f.frames.length,4);assert.equal(f.layers.length,3)
     assert.deepEqual([f.w,f.h],d.frameSize)
     assert.deepEqual([p.w,p.h],[4*f.w,f.h])
     for(const [i,frame] of f.frames.entries()){
       const cel=new Cel(0,0,f.w,f.h)
       frame.cels.forEach(c=>cel.paste(c))
       assert.equal(frame.duration,d.ms[i]);assert.equal(frame.duration,250)
       for(let x=0;x<f.w;x++){
         assert(cel.get(x,22*v)&255)
         for(let y=0;y<f.h;y++)assert.equal(cel.get(x,y),p.at(i*f.w+x,y))
       }
     }
   }
   const ref=png(path.join(dir,entry.files[res].front))
   for(const [suffix,box] of [['',meta.frameSize],['_fx',meta.effectsSize]]){
     const f=readAse(prefix+suffix+'.aseprite'),p=png(prefix+suffix+'.png')
     ase++;sh++
     assert.equal(f.frames.length,count)
     assert.deepEqual([p.w,p.h],[box[0]*8,box[1]*rows])
     assert.deepEqual([f.w,f.h],box)
     assert.deepEqual(f.tags,clips.map(c=>({from:c.start,to:c.start+c.count-1,name:c.key})))
     const ids=new Set()
     for(const clip of clips){
       const drawings=new Set()
       if(clip.move==='skill'){
         const marks=clip.events.filter(e=>e.event==='release').map(e=>e.ms)
         const delay={'克洛丝':100,'巡林者':100,'翎羽':200,'德克萨斯':150}[entry.name]
         if(delay)assert.equal(marks[1]-marks[0],delay)
         assert.equal(marks.length,delay?2:entry.name==='能天使'?5:1)
         if(entry.name==='白雪')assert.equal(clip.ms.slice(5).reduce((a,b)=>a+b,0),500)
       }
       if(clip.move==='tired')assert.equal(clip.ms.reduce((a,b)=>a+b,0),entry.name==='雷蛇'?1500:3000)
       if(clip.move==='hold'&&entry.name==='砾')assert.equal(clip.ms.reduce((a,b)=>a+b,0),4000)
       for(const e of clip.events)assert.equal(clip.ms.slice(0,e.frame).reduce((a,b)=>a+b,0),e.ms)
       for(const m of meta.anchors.slice(clip.start,clip.start+clip.count)){
         assert.equal(m.tag,clip.key)
         for(const a of [m.body.foot,m.body.pivot,m.body.grip,m.body.tip,m.fx.pivot,m.fx.tip,...m.fx.targets])assert(a&&a.length===2&&a.every(Number.isFinite),entry.name+clip.key+' invalid anchor')
       }
       for(let j=0;j<clip.count;j++){
         const i=clip.start+j,dx=(i%8)*f.w,dy=Math.floor(i/8)*f.h,fr=f.frames[i]
         assert.equal(fr.duration,clip.ms[j])
         let cel=new Cel(0,0,f.w,f.h)
         fr.cels.forEach((c,id)=>{if(ids.has(c))linked++;ids.add(c);if(f.layers[id].visible)cel.paste(c)})
         assert(!cel.empty)
         if(suffix==='_fx'){
           const [x,y,w,h]=clip.view
           assert(x>=0&&y>=0&&x+w<=f.w&&y+h<=f.h)
           const [l,t,r,b]=cel.box
           assert(l>=x&&t>=y&&r<x+w&&b<y+h)
         }
         drawings.add(zlib.crc32(cel.raw()))
         for(let y=0;y<f.h;y++)for(let x=0;x<f.w;x++)if(cel.get(x,y)!==p.at(dx+x,dy+y))throw Error(entry.name+' '+res+suffix+' '+[i,x,y])
         if(!i&&!suffix)for(let y=0;y<ref.h;y++)for(let x=0;x<ref.w;x++){
           let a=ref.at(x,y),b=cel.get(x+8*v,y+8*v)
           if((a&255)||(b&255))assert.equal(a,b)
         }
       }
       if(drawings.size<2)console.warn('static clip',entry.name,res+suffix,clip.key)
     }
   }
   for(const suffix of ['_effects','_under','_flash','_hit','_trail','_gear','_shadow']){
     let p=png(prefix+suffix+'.png')
     let [w,h]=['_gear','_shadow'].includes(suffix)?meta.frameSize:meta.effectsSize
     assert.deepEqual([p.w,p.h],[w*8,h*rows])
     assert(p.pixels.some((v,i)=>i%4===3&&v),prefix+suffix+' empty')
     sh++
   }
 }
}
assert.equal(new Set(entries.map(x=>x.id)).size,entries.length)
assert.equal(new Set(entries.map(x=>x.stars)).size,6)
assert.equal(new Set(entries.map(x=>x.role)).size,8)
assert.deepEqual(entries.map(e=>e.number),entries.map(e=>e.number).sort((a,b)=>(a??Infinity)-(b??Infinity)))
if(!process.argv.includes('--sprites'))assert.equal(portraits.size,entries.length)
assert.equal(fields,2)
console.log({originals:roster.length,extraFieldPairs:fields,portraits:portraits.size,actors:entries.length,clips:t,frames:n,atlases:sh,layeredDocuments:ase,linkedCels:linked})

