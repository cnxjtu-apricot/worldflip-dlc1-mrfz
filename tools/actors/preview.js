'use strict'
// Node.js · @napi-rs/canvas, 模板只对预览生效，原始帧和立绘始终保持独立。
const fs = require('node:fs'), path = require('node:path')
const { createCanvas, loadImage, GlobalFonts } = require('@napi-rs/canvas')
const {root}=require('./catalog'),out=path.resolve(__dirname,'../../build/预览')
fs.mkdirSync(out,{recursive:true})
const roster = require(path.join(root,'index.json')).filter(o=>o.sets)
const yahei=process.env.ART_FONT || 'C:/Windows/Fonts/msyhbd.ttc'
if(fs.existsSync(yahei))GlobalFonts.registerFromPath(yahei,'Atlas')
function label(ctx,value,x,y,size,color,align='left'){
 ctx.fillStyle=color;ctx.textAlign=align;ctx.font=size+'px "Atlas", "Microsoft YaHei", sans-serif';ctx.fillText(value,x,y)
}
function fill(ctx,x,y,w,h,c){
 ctx.fillStyle=c;ctx.fillRect(x,y,w,h)
}
const star=['#d8d8d8','#d3dfbb','#94cffe','#ccb0fc','#ffe499','#ffa467']
const tint=op=>star['一二三四五六'.indexOf(op.stars)]
const asset=(op,name)=>loadImage(path.join(root,op.dir,name+'.png'))
function frame(ctx,sheet,n,x,y,w,h,cellW=224,cellH=192){
 ctx.imageSmoothingEnabled=false
 ctx.drawImage(sheet,n%8*cellW,Math.floor(n/8)*cellH,cellW,cellH,x,y,w,h)
}
function front(op,move){return op.sets.large.find(c=>c.move===move)}
const peak = {"Castle-3": 4, "夜刀": 4, "黑角": 4, "香草": 4, "玫兰莎": 4, "米格鲁": 4, "白雪": 6, "凛冬": 4, "芙兰卡": 4, "能天使": 6, "银灰": 4, "阿消": 4, "雷蛇": 4, "芬": 4}
function measure(im,indices,w=224,h=192){
 const tmp=createCanvas(w,h), c=tmp.getContext('2d')
 for(const n of indices)frame(c,im,n,0,0,w,h,w,h)
 const bytes=c.getImageData(0,0,w,h).data
 let l=w,t=h,r=0,b=0
 for(let j=3;j<bytes.length;j+=4){
  if(!bytes[j])continue
  const p=j>>2,x=p%w,y=Math.floor(p/w)
  l=Math.min(l,x);r=Math.max(r,x+1);t=Math.min(t,y);b=Math.max(b,y+1)
 }
 return [l,t,r-l,b-t]
}
function fitted(im,indices,x,y,w,h,limit=3.3){
 const [left,top,bw,bh]=measure(im,indices)
 const s=Math.min(w/bw,h/bh,limit)
 return [Math.round(x+w/2-(left+bw/2)*s),Math.round(y+h/2-(top+bh/2)*s),Math.round(224*s),Math.round(192*s)]
}
async function sheet(mode){
 const art=mode===0,W=380,H=art?290:261,C=5,R=Math.ceil(roster.length/C),pad=24,top=94
 const board=createCanvas(W*C+2*pad,H*R+pad+top), c=board.getContext('2d')
 fill(c,0,0,board.width,board.height,'#101820')
 label(c,art?'释放立绘  /  干员图鉴':'技能定格  /  干员图鉴',pad+7,59,32,'#f1ecdc')
 label(c,roster.length+' 名干员      ·      8 个职业      /      '+(art?'独立透明立绘':'细绘版  ·  角色与特效合成'),board.width-pad-8,58,21,'#98d5c9','right')
 for(const [i,op] of roster.entries()){
  const x=pad+i%C*W,y=top+Math.floor(i/C)*H, im=await asset(op,art?'cutin':'large_fx')
  c.save();if(Math.floor(i/C)===R-1&&roster.length%C)c.translate((C-roster.length%C)*W/2,0);c.beginPath();c.rect(x+3,y+3,W-6,H-6);c.clip()
  const bg=c.createRadialGradient(x+W*.48,y+H*.44,5,x+W*.48,y+H*.4,220)
  bg.addColorStop(0,'#32485b');bg.addColorStop(1,'#192431');fill(c,x,y,W,H,bg)
  if(art){
   c.imageSmoothingEnabled=true;c.imageSmoothingQuality='high'
   c.drawImage(im,x+11,y+5,W-22,(W-22)/1.5)
  }else{
   const n=front(op,'skill').start+(peak[op.name]??5)
   frame(c,im,n,...fitted(im,[n],x+18,y+14,W-36,H-76))
  }
  fill(c,x+4,y+H-47,W-8,43,'#11202c')
  fill(c,x+4,y+H-47,4,43,tint(op))
  label(c,op.name,x+17,y+H-18,21,'#f6f0e1')
  label(c,art?op.stars+'星   /   '+op.role:(op.borrowed?'借用  ':'')+op.skill,x+W-17,y+H-18,17,tint(op),'right')
  c.restore()
 }
 const file=path.join(out,art?'释放立绘总览.png':'技能定格.png')
 fs.writeFileSync(file,board.toBuffer('image/png'))
 console.log(file)
}
module.exports={measure,fitted,root,out,roster,createCanvas,asset,tint,label,fill,frame,front}
async function compare(){
 const W=926,H=103,C=2,pad=24,top=130
 const board=createCanvas(W*C+2*pad,H*Math.ceil(roster.length/C)+top+pad),c=board.getContext('2d')
 fill(c,0,0,board.width,board.height,'#101820')
 label(c,'弹珠人动作对照  /  干员图鉴',pad+7,59,32,'#f1ecdc')
 label(c,'正身与背身     ·     15 × 16 原稿    /    31 × 32 动作帧',board.width-pad-8,58,21,'#98d5c9','right')
 const poses=[['idle',0,'待机'],['walk',2,'随队'],['attack',3,'攻击'],['skill',2,'起势'],['skill',4,'开技'],['victory',3,'庆祝'],['walk',2,'背身'],['skill',4,'背身开技']]
 for(let k=0;k<C;k++)poses.forEach(([,,name],j)=>label(c,name,pad+W*k+165+100*j,111,17,'#9fb7cd','center'))
 for(const [i,op] of roster.entries()){
   const x=pad+Math.floor(i/Math.ceil(roster.length/C))*W,y=top+i%Math.ceil(roster.length/C)*H,im=await asset(op,'small')
   fill(c,x+4,y+1,W-8,H-3,i%2?'#1a2734':'#1e2e3d')
   fill(c,x+715,y+1,W-719,H-3,'#21373e')
   label(c,op.name,x+17,y+47,19,'#fff7ed')
   label(c,op.stars+'星  '+op.role,x+17,y+73,15,tint(op))
   poses.forEach(([move,f],j)=>{
    const clip=op.sets.small.find(a=>a.move===move&&a.back===(j>=6))
    frame(c,im,clip.start+f,x+119+100*j,y+3,93,96,31,32)
   })
 }
 fs.writeFileSync(path.join(out,'弹珠人动作对照.png'),board.toBuffer('image/png'))
}
if(require.main===module)sheet(0).then(()=>sheet(1)).then(compare).catch(e=>{console.error(e);process.exitCode=1})
