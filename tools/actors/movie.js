'use strict'
const {out,roster,createCanvas,asset,tint,label,fill,frame,front,fitted}=require('./preview')
const path=require('node:path'),{spawn}=require('node:child_process'),{once}=require('node:events')
const W=1728,H=972,fps=30,duration=6,span=fps*duration
const dest=path.join(out,'角色动作.mp4')
const canvas=createCanvas(W,H),ctx=canvas.getContext('2d')
const segs=[['idle',0,1],['attack',1,1.9],['skill',1.9,3.5],['hold',3.5,4.85],['victory',4.85,6]]
function show(op,t){
 const [move,start,end]=segs.find(([,a,b])=>t>=a&&t<b)
 const sel=front(op,move)||front(op,'skill')
 const part=(t-start)/(end-start)
 let time=part*sel.ms.reduce((a,b)=>a+b,0)
 for(let i=0;i<sel.count;i++){
   if(time<sel.ms[i])return {n:i+sel.start,title:sel.title,part}
   time-=sel.ms[i]
 }
 throw Error(op.name+' invalid timing')
}
async function page(j){
 const board=createCanvas(W,H),c=board.getContext('2d'),actors=[]
 fill(c,0,0,W,H,'#101920')
 label(c,'干员动作图鉴',35,57,31,'#fff4dd')
 label(c,'技能立绘与像素动作',268,55,20,'#95d9c9')
 label(c,'分段对照     ·     '+String(j+1).padStart(2,'0')+'   /   '+Math.ceil(roster.length/3),W-35,55,21,'#b5c6d3','right')
 const count=Math.min(3,roster.length-j*3)
 for(let i=0;i<count;i++){
  const x=28+(3-count)*280+i*560,op=roster[j*3+i],shade=tint(op)
  const [art,fx]=await Promise.all([asset(op,'cutin'),asset(op,'large_fx')])
  const bg=c.createRadialGradient(x+273,309,5,x+273,309,363)
  bg.addColorStop(0,'#374b5e');bg.addColorStop(1,'#1c2a38')
  fill(c,x,88,552,852,'#1a2734');fill(c,x,88,552,397,bg)
  fill(c,x,88,552,4,shade)
  c.imageSmoothingEnabled=true;c.imageSmoothingQuality='high'
  c.drawImage(art,x+12,107,528,352)
  fill(c,x,479,552,102,'#12212d')
  label(c,op.name,x+22,521,30,'#fff6df')
  label(c,op.stars+'星  /  '+op.role,x+527,519,20,shade,'right')
  label(c,op.sourceSkill,x+22,560,21,shade)
  const ids=op.sets.large.filter(o=>segs.some(s=>s[0]===o.move)).flatMap(o=>o.ms.map((_,k)=>o.start+k))
  const view=fitted(fx,ids,x+24,596,504,271,4.3)
  actors.push({x,op,fx,view})
 }
 return {board,actors}
}
async function main(){
 const enc=spawn(process.env.FFMPEG||'ffmpeg',['-hide_banner','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgba','-s',W+'x'+H,'-r',String(fps),'-i','pipe:0','-an','-vcodec','libx264','-pix_fmt','yuv420p','-threads','6','-preset','veryfast','-crf','16','-movflags','+faststart',dest],{stdio:['pipe','ignore','inherit'],windowsHide:true})
 const finished=once(enc,'close')
 try{
  for(let j=0;j<roster.length/3;j++){
   const {board,actors}=await page(j)
   for(let t=0;t<span;t++){
    ctx.drawImage(board,0,0)
    for(const {x,op,fx,view} of actors){
     const {n,title,part}=show(op,t/fps)
     ctx.save();ctx.beginPath();ctx.rect(x,582,552,300);ctx.clip()
     frame(ctx,fx,n,...view)
     ctx.restore()
     label(ctx,title,x+23,915,21,'#a8decf')
     label(ctx,title==='技能维持'||title==='屏障衰减'?'持续段节选':'细绘版',x+527,915,17,'#9caebe','right')
     fill(ctx,x+171,906,196,4,'#354753')
     fill(ctx,x+171,906,Math.ceil(part*196),4,'#87cebc')
    }
    if(!enc.stdin.write(canvas.data()))await once(enc.stdin,'drain')
   }
   console.log(j+1,actors.map(a=>a.op.name).join(' '))
  }
 }finally{enc.stdin.end()}
 if((await finished)[0]!==0)throw Error('Encoder failed')
 console.log(dest)
}
main().catch(e=>{console.error(e);process.exitCode=1})
