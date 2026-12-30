'use strict'
// The sheet gives a close-up of the release. Target positions and repeated
// hit tests in battle are resolved by the skill, never by these sample pixels.
const {profile}=require('./storyboards')
const {PI,T,cos,sin,stroke,polar,arc,halo,star,spark,chip,orb,blade,burst,mark,trace,fly,soften}=require('./fx-ink')
const melee=['玫兰莎','芙兰卡','夜刀','砾','拉普兰德','德克萨斯','凛冬','因陀罗']
const pike=['香草','翎羽','推进之王','Castle-3','黑角','米格鲁','卡缇']
const arrows=['巡林者','安德切尔','流星','杰西卡','能天使','伊芙利特']
const friendly=['bloom','mend','song','ward','link','signal']
function basic(c){
 if(c.branch==='吟游者')return 'song'
 if(c.module==='heal'||c.branch==='守望者')return 'mend'
 if(c.module==='arts'||c.module==='slow_cast'||c.module==='splash')return 'bolt'
 if(c.branch==='钩索师')return 'chain'
 if(c.module==='ranged'||c.module==='mortar')return 'shot'
 if(melee.includes(c.base))return c.base==='因陀罗'?'claw':'cut'
 if(pike.includes(c.base))return 'pierce'
 if(arrows.includes(c.base))return 'shot'
 return 'bolt'
}
function thread(l,p,start,tip,phase,wiggle=2){
 let chain=[]
 for(let i=0;i<=8;i++){
  const [x,y]=fly(start,tip,i/8,wiggle*sin(phase))
  chain.push([x,y+(i%2-.5)*wiggle])
 }
 stroke(l,chain,p.m,2);stroke(l,chain,p.w)
}
function disc(l,x,y,p,r,t){
 for(let i=0;i<3;i++){
   let a=T*i/3+t
   arc(l,x,y,r,r*.47,a,T*.22,p.m,2);arc(l,x,y,r,r*.47,a+.14,T*.18,p.b)
   star(l,...polar(x,y,a,r,r*.47),p,2)
 }
}
function ribbon(l,p,x,y,t,a){
 const pts=[]
 for(let j=0;j<=10;j++)pts.push([x+j*2,y+sin(j*.53+t)*a])
 stroke(l,pts,p.m,3);stroke(l,pts,p.b,2);stroke(l,pts,p.w)
}
module.exports=function animate(c){
 const {name,move,f,tip,under,flash,trail,hit}=c
 const line=profile(name)
 if(!line)throw Error('缺少技能分镜 '+name)
 const {palette:p,mark:key}=line
 const skill=move==='skill',q=f-3
 const kind=skill?line.style:basic(line)
 const x=7,y=8,[tx,ty]=tip,origin=c.launch?.tip||tip
 const side=c.back?-1:1
 const cast=(a,b)=>mark(a,b[0],b[1],key,p)
 if(move==='ready'){
   star(flash,tx,ty,p,2+f);halo(under,tx,ty,p,3+f)
   return {}
 }
 if(move==='hold'){
   let a=T*f/4
   if(friendly.includes(line.style)){
     disc(under,7,13,p,10,f*.52)
     for(let i of [-1,1])cast(flash,[7+9*i,6-5*sin(a)*i])
   }else if(['song','vortex','summon','hex'].includes(line.style)){
     for(let i=0;i<3;i++){
       let t=a+i*T/3
       cast(sin(t)<0?under:trail,polar(x,y,t,12,9))
     }
   }else{
     for(let i=0;i<3;i++)cast(under,[x-6+5*i-side*f,12-(f+2*i)%4*4])
     halo(under,tx,ty,p,5+2*sin(a),1)
     star(flash,tx,ty,p,1+f%2)
   }
   return {}
 }
 if(move!=='attack'&&!skill)return {}
 if(q<0){
    if(skill){
      let a=f*.86,r=14-f*2
      disc(under,7,13,p,r,a)
      for(let i=0;i<3;i++)cast(under,polar(x,y,a+i*T/3,17-f*3,12-f))
    }
    if(f>0||skill){halo(under,tx,ty,p,3+f*2);star(flash,tx,ty,p,f+1)}
    return {}
 }
 if(q<2){halo(flash,...origin,p,(skill?9:6)-q*3);spark(flash,...origin,p,skill?6:4,5,.44)}
 const targets=[]
 let impact=[skill?44:32,6]
 const hitAt=(u,v,age,scale=1)=>{
   targets.push([u,v])
   if(age<0)return
   burst(hit,u,v,p,age,(skill?8:5)*scale,.24+age*.22)
   if(skill)for(let i of [-1,1])cast(hit,[u+i*(4+age*2),v-2-age*3+i*4])
 }
 switch(kind){
 case 'cut':case 'claw':case 'ice':case 'wolf':case 'cross':case 'lash':
   {let r=(skill?24:13)+Math.min(3,q)*3
    impact=[x+(skill?25:14),y]
    let width=skill?6:3,n=kind==='claw'?3:kind==='cross'||kind==='wolf'?2:1
    for(let i=0;i<n;i++){
      let a=-1.78+q*.32,b=.9+q*.32
      if(kind==='cross'&&i){a=2-q*.32;b=-1.32-q*.32}
      blade(trail,x-i*3,y+i*3,p,r-i*2,a,b,width,kind==='lash'?.46:.74)
      arc(trail,x-i*3,y+i*3,r+2-i*2,(r+2)*.67,a,.95,p.b)
    }
    for(let i=0;i<(skill?6:2);i++)cast(under,polar(x,y,-1.3+i*.44+q*.13,r+4+2*(i%2),r*.76))
    if(kind==='ice')for(let i=0;i<4;i++)chip(hit,24+i*4,12,p,2,1)
    if(kind==='wolf')for(let i=0;i<2;i++){
      let a=21+q*5,d=-7+14*i
      trail.poly([[a-12,d],[a,d-6],[a+1,d-3],[a+6,d-4],[a+8,d+1],[a+3,d+2],[a+5,d+5],[a-8,d+1]],p.m)
      trail.px(a+3,d-1,p.w)
    }
    if(kind==='lash')thread(trail,p,origin,[x+r,y],1+q,4)
    hitAt(...impact,q-1)
   }break
 case 'pierce':case 'beam':case 'shot':case 'jet':
   {const ranged=kind==='shot'||kind==='beam'||kind==='jet'||arrows.includes(line.base)
    let u=skill?(ranged?59:38):ranged?36:25
    impact=[u,ty]
    if(kind==='shot'){
       let lead=fly(origin,impact,Math.min(1,.4+q*.6))
       trace(trail,[lead[0]-8,lead[1]],lead,p,2)
    }else{
       trace(trail,origin,impact,p,skill?5:2)
       for(let k of [-1,1]){
         trace(trail,[tx,ty+k*(skill?5:2)],[u,ty],p,1)
         cast(trail,[u-6-4*q,ty+k*4])
       }
       if(kind==='jet')for(let i=0;i<7;i++)mark(trail,tx+5*i,ty+sin(i+q)*3,'flame',p)
    }
    hitAt(...impact,q-(kind==='shot'?1:0))
   }break
 case 'crush':case 'shock':case 'blast':
   {const cx=kind==='shock'?9:25
    impact=[cx,12]
    disc(under,cx,13,p,10+q*5,.23+q)
    for(let i=-3;i<=3;i++){
      let u=cx+i*(4+q),v=13-(3-Math.abs(i))*[2,5,4,3,2][q]
      if(kind==='shock')thread(under,p,[cx,11],[u,v],i+q)
      else trail.poly([[u-3,12],[u+Math.sign(i)*3,v],[u+2,11]],i%2===0?p.b:p.m)
      cast(kind==='shock'&&Math.abs(u-x)<9?under:trail,[u,v-3])
    }
    if(kind==='shock'){
      if(q<3)for(const dir of [-1,1])hitAt(cx+dir*(11+q*3),12,q,.45)
    }else hitAt(...impact,q)
   }break
 case 'chain':case 'link':case 'arc':
   {const n=skill?2:1
    for(let i=0;i<n;i++){
     let a=[40-3*q+i*5,y+(i===0?-7:8)]
     const k=fly(origin,a,Math.min(1,.56+.5*q))
     if(kind==='arc')thread(trail,p,origin,k,q,4)
     else{
       for(let j=0;j<10;j++){
         const pos=fly(origin,k,j/10,i===0?-3:4)
         arc(trail,...pos,2.4,1.3,0,T,j%2===0?p.b:p.w)
       }
       if(kind==='chain')arc(trail,k[0],k[1]+2,3,3,-1.3,4.9,p.w,2)
     }
     hitAt(...a,q-1,.78)
    }
    impact=targets[0]
   }break
 case 'ward':case 'signal':
   {impact=[18,7]
    for(let i of [-1,1]){
      let a=x+i*(12+q*1.55)
      under.poly([[x,0],[a,-5],[a,12],[x,20]],p.b+'4c')
      stroke(flash,[[x,0],[a,-5],[a,12],[x,20]],p.b,2)
      trail.line(a,-4,a,10,p.w)
      cast(trail,[a,8-q*3])
    }
    disc(under,7,12,p,13+q,f*.45)
    hitAt(...impact,q-1,.45)
   }break
 case 'bloom':case 'mend':case 'song':
   {let n=kind==='mend'?1:3
    for(let i=0;i<n;i++){
       let a=i===0?[36,7]:[25,i===1?-6:18],u=fly(origin,a,Math.min(1,.54+.5*q),4)
       trace(trail,origin,u,p,2)
       if(kind==='song')ribbon(trail,p,tx,ty,q,3)
       targets.push(a)
       if(q>0){
         disc(under,...a,p,5+q*.8,f+i)
         halo(hit,...a,p,8,1)
         mark(hit,a[0],a[1]-q*2,kind==='song'?'star':'plus',p)
         for(let j of [-1,1])cast(hit,[a[0]+5*j,a[1]+2-q*2])
       }
    }
    impact=targets[0]
   }break
 case 'meteor':case 'rain':
    for(let i=0;i<3;i++){
      let a=[24+i*12,i===1?-3:11]
      let v=fly([a[0]+8,-21],a,Math.min(1,.3+q*.46-.16*i))
      trace(trail,[v[0]+4,v[1]-10],v,p,4)
      orb(trail,...v,p,3)
      hitAt(...a,q-2,.83)
    }
    impact=targets[0];break
 case 'summon':case 'hex':case 'vortex':case 'field':
   {const cx=31,R=12+q*2
    disc(under,cx,11,p,R,q*.5)
    for(let j=0;j<5;j++){
      let H=kind==='summon'?7:4
      arc(trail,cx,10-j*3,R-j*1.43,H,q+j*.4,4.6,p.b,1+j%2)
      cast(trail,polar(cx,10-j*3,j*.87+q,R-j,5))
    }
    if(kind==='summon')for(let j=0;j<3;j++){
      let ax=cx-9+8*j,ay=-4-5*sin(j+q*.8)
      stroke(trail,[[ax,11],[ax-3,3],[ax+3,ay],[ax+5,ay+2]],p.m,4)
      stroke(trail,[[ax,11],[ax-3,3],[ax+3,ay],[ax+5,ay+2]],p.w)
    }
    impact=[cx,5];hitAt(...impact,q-1,.6)
   }break
 case 'burst':case 'bolt':case 'volley':case 'blastwave':case 'trap':
   {const n=kind==='volley'?3:1
    for(let j=0;j<n;j++){
      let a=[skill?44:34,y+(j-(n-1)/2)*12]
      let u=fly(origin,a,Math.min(1,(skill?.33:.44)+(skill?.45:.57)*q),kind==='burst'?6:0)
      trace(trail,[u[0]-7,u[1]],u,p,skill?3:1);orb(trail,...u,p,skill?3:2)
      cast(trail,u)
      if(kind==='burst'&&q>=1)halo(under,...a,p,12+q*2)
      if(kind==='trap')disc(under,...a,p,9,q)
      hitAt(...a,q-(skill?2:1),kind==='burst'?1.6:.78)
    }
    impact=targets[0]
   }break
 default:throw Error('Unknown cue '+kind)
 }
 if(q>2)for(const layer of [under,trail,flash,hit])soften(layer,q===3?.68:.33)
 return {impact,targets}
}
