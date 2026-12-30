'use strict'
const fs=require('node:fs'),path=require('node:path')
const {Cel,readAse,saveAse}=require('./cel')
const {collect,refresh,root}=require('./catalog')
// Characters with individually scripted equipment and timing retain their original drawing routines.
const bespoke=new Set(["银灰", "雷蛇", "芬", "克洛丝", "梓兰", "阿消", "杜林", "Lancet-2"])
const standard={poses:require('./poses'),equipment:require('./arms'),cast:require('./fx'),accents:require('./accents')}
const custom={poses:require('./poses-custom'),equipment:require('./arms-custom'),cast:require('./fx-custom'),accents:require('./accents-custom')}
const clips={
 idle:['待机呼吸',[410,230,310,270,95,380],true],
 walk:['随队移动',[110,110,110,110],true],
 deploy:['部署落地',[100,80,110,160]],
 launch:['蓄力起弹',[140,70,95]],
 hurt:['受击回稳',[65,90,130]],
 down:['失衡退场',[80,100,130,240]],
 victory:['胜利庆祝',[110,120,110,380,150,210]],
 ready:['就绪持姿',[300,290],true],
 attack:['普通攻击',[90,85,75,65,100,150]],
 skill:['技能释放',[130,115,120,90,95,125,130,180]],
 hold:['技能维持',[150,120,100,150],true],
 tired:['停攻缓冲',[240,870,390]]
}
const pass=['under','flash','trail','hit']
const make=(spec)=>new Cel(...spec)
const sheets=(frames,spec,key)=> {
 const [x,y,w,h]=spec,dst=new Cel(0,0,w*8,h*Math.ceil(frames.length/8))
 frames.forEach((a,i)=>dst.paste(a[key],i%8*w-x,Math.floor(i/8)*h-y))
 return dst
}
function customTiming(meta,move,back,start){
 const [title,ms,loop=false]=clips[move], events=[],key=(back?'back_':'front_')+move
 let time=ms.slice(),label=title
 if(move==='attack'){
   if(meta.name==='Lancet-2')label='普通治疗'
   if(meta.name==='雷蛇')time=[55,60,45,55,90,115]
   events.push({frame:3,event:meta.name==='Lancet-2'?'heal':'release'})
 }
 if(move==='skill'){
   events.push({frame:3,event:'release'})
   if(meta.name==='克洛丝'){
     time=[105,100,80,50,50,85,115,180]
     events.push({frame:5,event:'release'})
   }else if(meta.name==='雷蛇')time=[85,75,95,85,80,75,80,125]
   else if(meta.name==='银灰')time=[75,70,70,75,75,90,85,110]
 }
 if(move==='deploy')events.push({frame:2,event:'land'})
 events.forEach(e=>e.ms=time.slice(0,e.frame).reduce((a,b)=>a+b,0))
 return {key,move,back,title:label,ms:time,loop,start,count:time.length,events}
}
function tagFrame(meta,move,back,start){
 if(bespoke.has(meta.name))return customTiming(meta,move,back,start)
 const {name}=meta
 const [title,ms,repeat=false]=clips[move], events=[],key=(back?'back_':'front_')+move
 let time=ms.slice(),label=title,loop=repeat
 const emit=(frame,event,extra={})=>events.push({frame,event,...extra})
 if(move==='attack'){
   const care=(meta.role==='医疗'&&meta.branch!=='咒愈师')||['吟游者','守望者'].includes(meta.branch)
   if(care)label='普通治疗'
   if(name==='安洁莉娜') label='技能期施法'
   emit(3,care?'heal':'release')
 }
 if(move==='skill'){
   const paired={'巡林者':50,'翎羽':100,'德克萨斯':75}[name]
   if(paired){
     time=[110,95,100,paired,paired,100,125,155]
     emit(3,'release',{order:1});emit(5,'release',{order:2})
   }else if(name==='能天使'){
     time=[110,75,70,60,60,60,60,135]
     for(let i=0;i<5;i++)emit(3+i,'release',{order:i+1})
   }else{
     emit(3,'release')
     if(name==='白雪'){
       time=[110,105,95,65,65,155,155,190]
       emit(5,'anchor',{track:'trail',loopFrames:[5,7],iterations:3,periodMs:500})
     }else if(name==='推进之王')time=[85,95,105,92,78,93,98,130]
     else if(meta.role==='医疗'||name==='卡缇')time=[135,110,105,110,100,120,140,150]
     else if(['芙兰卡','拉普兰德','因陀罗','夜刀'].includes(name))time=[110,86,74,65,78,105,125,150]
   }
 }
 if(move==='hold'){
   if(name==='砾'){time=[1000,1000,1000,1000];loop=false;label='屏障衰减'}
   if(name==='伊芙利特'){time=[250,250,250,250];emit(0,'burn')}
   if(name==='艾雅法拉'){time=[125,125,125,125];emit(0,'eruption')}
   if(name==='白面鸮'){time=[225,225,225,225];emit(0,'heal')}
   if(name==='凛冬'){time=[250,250,250,250];emit(0,'support')}
 }
 if(move==='tired'){label='停攻恢复';time=[480,1800,720]}
 if(move==='deploy'){
   emit(2,'land')
   if(name==='砾')emit(2,'barrier',{firstDeployment:true})
 }
 events.forEach(e=>e.ms=time.slice(0,e.frame).reduce((a,b)=>a+b,0))
 return {key,move,back,title:label,ms:time,loop,start,count:time.length,events}
}
function build(meta,s,folder) {
  const small=s===1,name=meta.name,base=small?'small':'large'
  const {poses:{model,motion,drawBody},equipment,cast,accents}=bespoke.has(name)?custom:standard
  const native=readAse(path.join(root,meta.dir,'front_'+base+'.aseprite'))
  const sourceBody=new Cel(0,0,native.w,native.h)
  native.layers.forEach((l,i)=>{if(l.visible&&l.name!=='投影')sourceBody.paste(native.frames[0].cels[i])})
  const ground=sourceBody.box[3]
  const front=model(native,name,false),backModel=small?model(native,name,true):null
  const spec=[-8*s,-8*s,32*s-1,32*s],wide=[-32*s,-40*s,112*s,96*s]
  const cols=front.parts.length,idx=cols+3
  const layers=['地影','装备 · 后方',...front.parts.map(a=>a.name),'背身 · 后脑与衣摆','表情 · 眼睑','装备 · 前方','手臂 · 发力','识别光与庆祝'].map((name,i)=>({name,visible:i!==0}))
  const work=layers.map(x=>({...x}))
  const fxLayers=['起势 · 后景','人物 · 合成参考','出手 · 前景','轨迹 · 弹体','命中 · 落点'].map(name=>({name}))
  const frames=[],fxFrames=[],list=[],tags=[],all=[],anchors=[]
  for(const back of small?[false,true]:[false]){
    const shape=back?backModel:front
    for(const move in clips){
      if(move==='tired'&&!['雷蛇','远山'].includes(name)||move==='hold'&&!meta.seconds&&!meta.sustained)continue
      const tag=tagFrame(meta,move,back,all.length)
      list.push(tag)
      let launch,launch2
      tags.push({name:tag.key,from:tag.start,to:tag.start+tag.count-1,loop:tag.loop})
      tag.ms.forEach((duration,f)=>{
        const cels=layers.map(()=>make(spec))
        const selection=back?[cels[idx-1]]:cels.slice(2,idx-1)
        const pose={name,move,f,s,back,...motion(name,move,f,s,back)}
        if(native.layers[0].name==='投影')cels[0].paste(native.frames[0].cels[0])
        drawBody(shape,pose,selection,cels[idx],cels[idx+3])
        const {grip,tip}=equipment({...pose,hand:cels[idx+2],gear:cels[idx+1],rear:cels[1]})
        const actor=make(spec)
        cels.forEach((cel,i)=>{
          if(cel.lost>0)console.warn('clip',name,base,tag.key,f,layers[i].name,cel.lost)
          if(layers[i].visible)actor.paste(cel)
        })
        const fx=Object.fromEntries(pass.map(key=>[key,make([-32,-40,112,96])]))
        const timing={tip:tip.map(x=>Math.round(x/s)),s:1,dx:pose.dx/s,dy:pose.dy/s}
        if((move==='skill'||move==='attack')&&f===3)launch=timing
        if(move==='skill'&&f===5)launch2=timing
        const {impact,targets}=cast({...pose,...fx,...timing,launch,launch2})
        const composite=make(wide),film=make(wide)
        const draw={actor,shadow:cels[0],composite,film}
        for(const key of pass){
          if(fx[key].lost)console.warn('fx outside',name,base,tag.key,f,key,fx[key].lost)
          draw[key]=make(wide).paste(fx[key],0,0,s)
        }
        if(!small)accents({...pose,tip,draw,impact})
        for(const key of pass)if(draw[key].lost)throw Error('Out of bounds '+[name,tag.key,key,f])
        draw.gear=make(spec).paste(cels[1]).paste(cels[idx+1]).paste(cels[idx+2])
        const body=make(wide).paste(actor)
        const sequence=[draw.under,body,draw.flash,draw.trail,draw.hit]
        sequence.forEach(a=>composite.paste(a))
        pass.forEach(k=>film.paste(draw[k]))
        if(!composite.box.every(Number.isFinite)||actor.empty)throw Error('bad cel')
        all.push(draw);frames.push({duration,cels});fxFrames.push({duration,cels:sequence})
        const origin=small?[7,8]:[15,16],feet=bespoke.has(name)?(small?[7,name==='芬'||name==='Lancet-2'?14:13]:[15,28]):[origin[0],ground]
        const toBox=([x,y],box)=>[x-box[0],y-box[1]]
        anchors.push({tag:tag.key,frame:f,ms:duration,body:{foot:toBox(feet,spec),pivot:toBox(origin,spec),grip:toBox(grip,spec),tip:toBox(tip,spec)},
          fx:{pivot:toBox(origin,wide),tip:toBox(tip,wide),impact:impact?toBox(impact.map(c=>c*s),wide):null,targets:(targets||(impact?[impact]:[])).map(p=>toBox(p.map(c=>c*s),wide))}})
      })
    }
  }
  // Per-clip framing for the offline viewer, independent of the battle origin.
  for(const clip of list){
    const boxes=all.slice(clip.start,clip.start+clip.count).map(d=>d.composite.box)
    const l=Math.min(...boxes.map(a=>a[0])),t=Math.min(...boxes.map(a=>a[1]))
    const r=Math.max(...boxes.map(a=>a[2])),b=Math.max(...boxes.map(a=>a[3]))
    clip.view=[l-wide[0],t-wide[1],r-l+1,b-t+1]
  }
  const srcfile=path.join(folder,base)
  saveAse(srcfile+'.aseprite',{w:spec[2],h:spec[3],layers:work,frames,tags})
  saveAse(srcfile+'_fx.aseprite',{w:wide[2],h:wide[3],layers:fxLayers,frames:fxFrames,tags})
  const tiles={actor:[spec,''],composite:[wide,'_fx'],gear:[spec,'_gear'],shadow:[spec,'_shadow'],film:[wide,'_effects'],...Object.fromEntries(pass.map(k=>[k,[wide,'_'+k]]))}
  for(const [key,[board,suffix]] of Object.entries(tiles))sheets(all,board,key).save(srcfile+suffix+'.png')
  const note={id:meta.id,name,skill:meta.skill,window:meta.window,seconds:meta.seconds,sourceSize:[native.w,native.h],columns:8,count:frames.length,frameSize:spec.slice(2),effectsSize:wide.slice(2),bodyTopLeft:[24*s,32*s],sheet:base,clips:list,anchors}
  if(name==='伊芙利特')note.field=require('./field')(srcfile,s)
  fs.writeFileSync(srcfile+'.json',JSON.stringify(note,null,2))
  return {base,list,all,spec,wide,field:note.field}
}
function main(){
  const only=process.argv.slice(2)
  const roster=collect().filter(m=>m.cue)
  for(const key of only)if(!roster.some(m=>[m.name,m.id].includes(key)))throw Error('无动作制作配置 '+key)
  for(const card of roster){
    if(only.length&&!only.includes(card.name)&&!only.includes(card.id))continue
    for(const s of [1,2])build(card,s,path.join(root,card.dir))
    console.log(card.name)
  }
  return refresh()
}
module.exports={main,build,clips}
if(require.main===module)main()
