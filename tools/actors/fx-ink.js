'use strict'
// Pixel vocabulary in the 112×96 logical effect cell. Body center (7,8).
// alpha is straight RGBA. Keep the interruption gaps and stepped highlights.
const colors = {
  'Castle-3':'6d3b13 e77610 ffb719 fffcca',
  夜刀:'684018 eaa430 ffda5e fff5bf',
  黑角:'123775 166ad9 61cbff e7faff',
  巡林者:'10366f 1572d7 67cdff f3ffff',
  '12F':'822426 de5716 ffac18 fffac5',
  香草:'485821 679c27 c8f347 fffcc3',
  翎羽:'643248 c8781b ffb949 fff8d8',
  玫兰莎:'562268 c12b76 ff6cae fff3f5',
  卡缇:'325e82 27bea7 8effcb ffffd9',
  米格鲁:'6b3535 d37827 ffb62f fff7cb',
  安德切尔:'743922 e77910 ffbd27 fffac9',
  炎熔:'571651 b82285 ff6741 fff2a2',
  芙蓉:'397063 36be74 b5f584 fffdda',
  夜烟:'541333 b61451 ff3d55 fff2d5',
  远山:'3e2362 7e43c5 c284ff fffee6',
  杰西卡:'2c3050 5b6892 b9cafc f4faff',
  流星:'455520 77aa39 c7f64d fff9ad',
  白雪:'293f79 1aa9da 64e4fd f8ffff',
  砾:'64244e c3336a ff89ad fff1eb',
  白面鸮:'295380 1db3bd 70f2df edfffc',
  凛冬:'58223c b22038 ff5142 fff6d7',
  德克萨斯:'7b3d1b f3901c ffbe37 fff6cf',
  芙兰卡:'8c2739 e75c32 ffad3b ffffbe',
  因陀罗:'813a26 de6112 ffb428 fff9cd',
  拉普兰德:'282345 593886 b594ed ffffff',
  能天使:'762843 e14c39 ffbb4e fffdda',
  推进之王:'73402a c77827 ffd263 fffad4',
  伊芙利特:'782527 eb3721 ff961d ffffa9',
  艾雅法拉:'741831 e0332d ff9462 fff6bc',
  安洁莉娜:'563383 8d4cc8 ff66eb fffaea',
}
const palettes = Object.fromEntries(Object.entries(colors).map(([k,str])=>{
  const [d,m,b,w]=str.split(' ')
  return [k,{d,m,b,w}]
}))
require('./storyboards').attachInk(palettes)
const PI=Math.PI, T=2*PI, cos=Math.cos, sin=Math.sin, R=Math.round
function stroke(l,pts,c,size=1){
  for(let i=1;i<pts.length;i++)l.line(...pts[i-1],...pts[i],c,size)
}
function path(l,x,y,pts,c,size=1){stroke(l,pts.map(([a,b])=>[x+a,y+b]),c,size)}
function patch(l,x,y,pts,c){l.poly(pts.map(([a,b])=>[x+a,y+b]),c)}
function polar(x,y,a,r,h=r){return [x+cos(a)*r,y+sin(a)*h]}
function arc(l,x,y,r,h,start,span,c,w=1){
  const n=Math.max(4,Math.ceil(Math.abs(span)*Math.max(r,h)/2))
  stroke(l,Array.from({length:n+1},(_,j)=>polar(x,y,start+span*j/n,r,h)),c,w)
}
function halo(l,x,y,p,r,soft=0){
  if(r<=0)return
  l.circle(x,y,r,p.m+(soft?'16':'26')).circle(x,y,r*.73,p.m+(soft?'22':'52'))
    .circle(x,y,r*.49,p.b+(soft?'30':'78')).circle(x,y,r*.28,p.w+(soft?'46':'9e'))
}
function star(l,x,y,p,r=2){
  if(r<1){l.px(x,y,p.b);return}
  l.line(x-r+1,y,x+r-1,y,p.b).line(x,y-r,x,y+r,p.b)
  if(r>=3){
    l.px(x-1,y-1,p.b).px(x+1,y+1,p.b).px(x+1,y-1,p.b).px(x-1,y+1,p.b)
    l.line(x-r+2,y,x+r-2,y,p.w).line(x,y-r+1,x,y+r-1,p.w)
  }
  l.px(x,y,p.w)
}
function spark(l,x,y,p,r,n=5,phi=.11,fade=false){
  for(let i=0;i<n;i++){
    const a=phi+T*i/n,dist=r*(1-.13*(i%3))
    l.line(...polar(x,y,a,dist*(fade?.88:.61)),...polar(x,y,a,dist),(i%2?p.w:p.b)+(fade?'a9':'ff'))
  }
}
function chip(l,x,y,p,r=1,s=1){
  patch(l,x,y,[[0,0],[r,-2*r*s],[3*r,-3*r*s],[2*r,-r*s]],p.m)
  l.line(x+r,y-r*s,x+3*r,y-3*r*s,p.b).px(x+2*r,y-2*r*s,p.w)
}
function orb(l,x,y,p,r){
  l.circle(x,y,r+1,p.d+'bc').circle(x,y,r,p.m).circle(x,y,r-1,p.b)
  if(r>1)l.circle(x-.35*r,y-.35*r,r*.46,p.w)
  l.px(x,y,p.w)
}
// Width changes over the circular path. The light is concentrated near the head.
function blade(l,x,y,p,r,start,end,width=4,h=1,shade='ff'){
  const a=[],b=[],e=[],c=[], n=26
  for(let i=0;i<=n;i++){
    const t=i/n,theta=start+(end-start)*t
    const w=Math.sin(t*PI)*width*(.6+.6*t)
    a.push(polar(x,y,theta,r,r*h))
    b.unshift(polar(x,y,theta,r-w,(r-w)*h))
    e.push(polar(x,y,theta,r-w*.42,(r-w*.42)*h))
    c.push(polar(x,y,theta,r-w*.18,(r-w*.18)*h))
  }
  l.poly(a.concat(b),p.m+shade)
  l.poly(a.concat(e.reverse()),p.b+shade)
  stroke(l,c.slice(7,-3),p.w+shade)
}
function burst(l,x,y,p,age=0,r=8,turn=.27){
  if(age<0)return
  if(age>=2){spark(l,x,y,p,r+age,4,turn,true);return}
  const a=age===0
  for(let i=0;i<7;i++){
    const phi=T*i/7+turn
    const dist=r*(i%3===0?1.27:i%3===1?.94:.68)
    const near=a?1:dist*.66
    const tip=polar(x,y,phi,dist+(a?0:2))
    const edge=polar(x,y,phi,near)
    l.poly([edge,polar(...edge,phi+1.52,a?2:1),tip,polar(...edge,phi-1.52,a?2:1)],i%2?p.m:p.b)
    l.line(...edge,...tip,i%2?p.b:p.w)
  }
  if(a){l.circle(x,y,3,p.b);star(l,x,y,p,4)}
}
const drops={
  leaf:['....w','..bwb','.bwm.','mm...'],
  petal:['..bb.','.bwwb','mbwb.','mm...'],
  ember:['..b.','.mb.','mbwb','.bw.'],
  flame:['...b.','.b.m.','.mbb.','mbwbm','mbwwb','.mwb.'],
  shard:['..w.','.bwb','mbb.','.m..'],
  leaf2:['.b...','.wb..','.bwb.','..bmb','...md'],
  cog:['..bb..','bmwwmb','mw..wm','mw..wm','bmwwmb','..bb..'],
  star:['..b..','.mwm.','bwwwb','.mwm.','..b..'],
  snow:['.b.b.','b.w.b','.www.','b.w.b','.b.b.'],
  claw:['....b','..bwb','.bwm.','bm...','m....'],
  plus:['..b..','..w..','bwwwb','..w..','..b..'],
  scale:['..b..','.bwb.','bwwwb','.bwb.','..m..'],
  rose:['..mbb..','.bwbwm.','mbbmbwb','bwmwbmb','mbbmbbm','.mwbmm.','..mbm..'],
  wing:['.......bb','....bbwwb','..bbwwwm.','.bwwmb...','bwmmbwb..','mmbwb....','bwm......','m........'],
  dagger:['.w.','.w.','bwb','bwb','bwb','bwb','bwb','bwb','.b.','mbm','.m.','.m.'],
}
function mark(l,x,y,key,p){
  const rows=drops[key]
  l.stamp(x-Math.floor(rows[0].length/2),y-Math.floor(rows.length/2),rows,p)
}
function stream(l,x0,y0,x1,y1,p,phase,key,n=8,rise=6){
  for(let i=0;i<n;i++){
    const t=(i+phase)/n
    if(t<0||t>1)continue
    const u=x0+(x1-x0)*t, v=y0+(y1-y0)*t-Math.sin(t*PI)*rise
    if(i%3===1)mark(l,u,v,key,p)
    else if(i%2)l.px(u,v,p.b)
    else star(l,u,v,p,1)
  }
}
function stampFill(l,x,y,p,w,h){
  const dx=Math.max(2,Math.round(w*.33))
  patch(l,x,y,[[-w,-h+2],[-dx,-h],[dx,-h],[w,-h+2],[w-1,h-3],[0,h],[-w+1,h-3]],p.m+'81')
  path(l,x,y,[[-w,-h+2],[-dx,-h],[dx,-h],[w,-h+2],[w-1,h-3],[0,h],[-w+1,h-3],[-w,-h+2]],p.b)
  path(l,x,y,[[-w+1,-h+2],[-dx,-h],[dx,-h],[w-1,-h+2]],p.w)
  l.line(x,y-h+2,x,y+h-1,p.b)
}
function trace(l,start,end,p,width=3){
  l.line(...start,...end,p.m+'ac',width)
  l.line(...start,...end,p.b,Math.max(1,width-2))
  const [x0,y0]=start,[x1,y1]=end
  l.line(x0*.6+x1*.4,y0*.6+y1*.4,x1,y1,p.w)
}
function fly(a,b,t,rise=0){return [a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t-sin(PI*t)*rise]}
function soften(l,alpha){
  l.each((x,y,c)=>l.px(x,y,((c&0xffffff00)|R((c&255)*alpha))>>>0))
}
module.exports={palettes,PI,T,cos,sin,R,stroke,path,patch,polar,arc,halo,star,spark,chip,orb,blade,burst,mark,stream,stampFill,trace,fly,soften}
