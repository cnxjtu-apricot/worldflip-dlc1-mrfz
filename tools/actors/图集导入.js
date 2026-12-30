'use strict'
// Production import of the original ImageGen RGBA atlases. No redrawing or
// colour changes here. Only cell extraction, grid sampling and placement.
const {PNG}=require('pngjs'), {Cel,readAse,saveAse}=require('./cel')
const path=require('node:path'),fs=require('node:fs'),assert=require('node:assert/strict')
const {root}=require('./catalog'), base=path.join(__dirname,'../../content/角色设计/特写图集')
const read=file=>PNG.sync.read(fs.readFileSync(path.join(base,file+'.png')))
function slice(p,left,top,right,bottom,threshold=45){
  const {width:w,data}=p
  let x0=right,y0=bottom,x1=left,y1=top
  let visible=0
  for(let y=top;y<bottom;y++)for(let x=left;x<right;x++){
    if(data[(y*w+x)*4+3]<=threshold)continue
    x0=Math.min(x,x0);y0=Math.min(y,y0);x1=Math.max(x,x1);y1=Math.max(y,y1)
    visible++
  }
  assert(visible>(right-left)*(bottom-top)*.035,'empty region')
  return [x0,y0,x1+1,y1+1]
}
// Move the two cut lines inside the transparent gutters, separately on
// each row. An alpha crossing is a signal for manual inspection.
function divide(p,axis,start,end){
  let W=p.width,H=p.height
  const N=axis?H:W
  const range=Math.floor(N*.135),middle=N>>1
  let best=Infinity,cut=middle,pixels=0
  for(let i=middle-range;i<middle+range;i++){
    let across=0,weight=0
    for(let j=start;j<end;j++){
      const a=p.data[(axis?i*W+j:j*W+i)*4+3]
      if(a>128)across++
      weight+=a*a/65025
    }
    const score=across*30+weight+.006*Math.abs(i-middle)
    if(score<best){best=score;cut=i;pixels=across}
  }
  return [cut,pixels]
}
function forms(){
  const p=read('front_forms')
  const ids=[['暮落(集成战略)','512','char_512_aprot',5,'Shalem (Integrated Strategies)','暮落_4025'],['“暴躁铁皮”','618','char_618_acrbot',6,'Iron Salvager','Friston-3_4093']]
  const csv=path.join(root,'干员索引.csv')
  for(let j=0;j<ids.length;j++){
    const [name,code,id,rarity,english,ref]=ids[j],sub=name+'_'+code,dir=path.join(root,sub)
    fs.mkdirSync(dir,{recursive:true})
    const [x,y,r,b]=slice(p,j*p.width/2,0,(j+1)*p.width/2,p.height,120)
    for(let s of [1,2]){
      let size=s===1?'small':'large',w=s*16-1,h=16*s
      let src=readAse(path.join(root,ref,'front_'+size+'.aseprite'))
      const w0=(j?14:11)*s+1,h0=(j?13:14)*s
      const dx=(w-w0)>>1,dy=h-h0-2*s
      const out=new Cel(0,0,w,h), upper=new Cel(0,0,w,h),lower=new Cel(0,0,w,h)
      for(let a=0;a<w0;a++)for(let d=0;d<h0;d++){
        let xx=x+Math.floor((a+.5)/w0*(r-x)),yy=y+Math.floor((d+.5)/h0*(b-y))
        let c=p.data.readUInt32BE(4*(xx+p.width*yy))
        if((c&255)<96)continue
        out.px(a+dx,d+dy,c)
        ;(d+dy<9*s?upper:lower).px(a+dx,d+dy,c)
      }
      const file=path.join(dir,'front_'+size)
      out.save(file+'.png')
      saveAse(file+'.aseprite',{w,h,layers:[{name:'投影',visible:false},{name:j?'底盘与履带':'作战服与肩甲'},{name:j?'机身护板':'头发与眼睛'}],frames:[{duration:120,cels:[src.frames[0].cels[0],lower,upper]}],tags:[]})
    }
    if(!fs.readFileSync(csv,'utf8').includes('"'+id+'"')){
      const row=[name,rarity,'重装',j?'卫戍协议':'集成战略',english, ...['small','large'].flatMap(key=>['png','aseprite'].map(suf=>sub+'/front_'+key+'.'+suf)),id,code,sub]
      fs.appendFileSync(csv,(fs.readFileSync(csv,'utf8').endsWith('\n')?'':'\r\n')+'"'+row.join('","')+'"\r\n')
    }
  }
}
function importSheet(file){
  const p=read(file),W=p.width,H=p.height
  assert(p.alpha,'expected transparent image')
  const meta=JSON.parse(fs.readFileSync(path.join(base,file+'.json'),'utf8'))
  const names=meta.referenced_image_paths.map(f=>f.split('/')[1])
  assert(names.length===4,'A cut-in sheet needs four references')
  const [split,across]=divide(p,true,0,W)
  let problems=[],data=[]
  for(let j=0;j<2;j++){
    let top=j?split:0,bottom=j?H:split
    const [splitX,crossed]=divide(p,false,top,bottom)
    for(let k=0;k<2;k++){
      const i=2*j+k,dir=names[i]
      if(dir==='extra'||file==='cast_109'&&i===3)continue
      const left=k?splitX:0,right=k?W:splitX
      const [a,b,c,d]=slice(p,left,top,right,bottom,90)
      if(across||crossed||a-left<=1||b-top<=1||right-c<=1||bottom-d<=1)problems.push([dir,across,crossed,[a-left,b-top,right-c,bottom-d]])
      const w=768,h=512,out=new PNG({width:w,height:h,fill:true})
      let x0=Math.max(left,a-14),x1=Math.min(right,c+14),y0=Math.max(top,b-14),y1=Math.min(bottom,d+14)
      const factor=Math.min(1,(w-12)/(x1-x0),(h-10)/(y1-y0))
      const tw=Math.round(factor*(x1-x0)),th=Math.round(factor*(y1-y0))
      const dx=(w-tw)>>1,dy=(h-th)>>1
      for(let y=0;y<th;y++){
        const row=(y+dy)*w+dx
        const srcrow=(y0+Math.floor((y+.5)/th*(y1-y0)))*W+x0
        for(let x=0;x<tw;x++)out.data.writeUInt32BE(p.data.readUInt32BE(4*(srcrow+Math.floor((x+.5)/tw*(x1-x0)))),(row+x)*4)
      }
      assert(!dir.includes('..')&&!dir.includes('\\'))
      const outFile=path.join(root,dir,'cutin.png')
      fs.writeFileSync(outFile,PNG.sync.write(out))
      data.push({dir,rect:[x0,y0,x1-x0,y1-y0],width:tw,height:th})
    }
  }
  fs.writeFileSync(path.join(base,file+'.cells.json'),JSON.stringify({data,problems},null,2))
  if(problems.length)console.warn('check',file,JSON.stringify(problems))
  else console.log(file,names.join('、'))
}
if(require.main===module)for(let key of process.argv.slice(2))if(key==='forms')forms();else importSheet('cast_'+key.padStart(3,'0'))
module.exports={forms,importSheet}
