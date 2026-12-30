'use strict'
// Every layer shares the old 8-operator API. Coordinates are relative to the native
// front image, not the expanded Aseprite box. p is the current ink, q the local
// release phase. Traces leave the hand once and never inherit recovery offsets.
const {
  palettes,PI,T,cos,sin,R,stroke,path,patch,polar,arc,halo,star,spark,chip,orb,blade,
  burst,mark,stream,stampFill,trace,fly,soften
}=require('./fx-ink')
const COLD={d:'182947',m:'158cbc',b:'55f7ff',w:'ffffff'}
const RENEW={d:'225251',m:'29bb8a',b:'86f6c3',w:'fdffe2'}
const SUN={d:'7b4127',m:'e29938',b:'ffdb64',w:'fffdde'}
function target(c,x,y){
  const point=[R(x),R(y)]
  if(!c.impact)c.impact=point
  if(!c.targets.some(([a,b])=>a===point[0]&&b===point[1]))c.targets.push(point)
}
function lightUp(c){
  const {x,y,p,tip:[u,v],f,under,flash,skill}=c
  halo(under,u,v,p,skill?3+f*2:3)
  if(f!==0)star(flash,u,v,p,f===1?1:2)
  if(!skill)return
  if(f===2) {
    for(const dir of [-1,1]){
      const a=dir*PI/2
      path(under,u,v,[[dir*6,dir*6],[dir*4,dir*5],[dir*2,dir*3]],p.b+'bc')
      mark(under,...polar(u,v,a,7,8),'shard',p)
    }
  }
  // A foreshortened pool at the feet, only during the brief ignition.
  const r=[6,9,12][f]
  arc(under,x,y+6,r,Math.ceil(r/3),PI*.93,PI*1.45,p.m+'ac',2)
  arc(under,x,y+6,r,Math.ceil(r/3),.23,1.4,p.b)
}
function ribbon(c,at,aim,phase,key){
  const {trail,under,hit,p}=c
  const a=fly(at,aim,Math.min(1,.22+phase*.38),11)
  if(phase<3){
    const b=fly(at,aim,Math.max(0,phase*.38-.14),11)
    trace(under,b,a,p,2)
    mark(trail,...a,key,p)
    star(trail,a[0]-3,a[1]+1,p,1)
  }
  if(phase>=2){
    target(c,...aim)
    spark(hit,...aim,p,6+(phase-2)*2,6,.2+phase*.38,phase===4)
    if(phase===2)star(hit,...aim,p,3)
    if(phase===3)mark(hit,aim[0],aim[1]-2,key,p)
  }
}
function radiant(c,x,y,n=0,rev=1){
  const {p,under,trail}=c
  const r=8+n*4
  arc(under,x,y+6,r,3+n*.9,n*.4,T*.77,p.m+'7f',2)
  arc(trail,x,y+6,r,3+n*.9,.12+n*.36,T*.31,p.b)
  arc(trail,x,y+6,r-3,2+n*.9,PI*.94+n*.45,T*.30,p.w)
  for(let i=-1;i<=1;i+=2)star(trail,x+i*(r-2),y+4-3*n+i*rev,p,1+n%2)
}
function slash(c,r,start,end,heavy=true,p=c.p){
  const {x,y,under,trail,hit,flash,q}=c
  const hx=x+r*.86,hy=y-1
  if(q<=1){
    blade(under,x,y,p,r+2,start,end,6,1,'4a')
    blade(trail,x,y,p,r+q,start+q*.72,end+.25*q,heavy?4:2.3,1,q?'c6':'ff')
    if(heavy)arc(trail,x,y,r-4,r-4,start+.16,1.1,p.b+'a1')
    if(!q)star(flash,...c.tip,p,2)
  }
  target(c,hx,hy)
  burst(hit,hx,hy,p,q,heavy?6:4,end)
}
function thrust(c,reach=24,phase=c.q,aimY=8){
  const {x,y,under,trail,hit,flash,p,tip}=c
  const a=x+reach, b=aimY, start=Math.max(x+5,tip[0]-4)
  if(phase===0){
    star(flash,...tip,p,3)
    patch(under,a,b,[[-reach+5,5],[-11,1],[0,-1],[-4,1]],p.m+'89')
    patch(trail,a,b,[[-reach+6,1],[-7,-3],[1,0],[-7,2]],p.b)
    trace(trail,[start,b+1],[a,b],p,1)
    path(trail,a,b,[[-15,-3],[-6,-4],[-4,-3]],p.b+'af')
  }else if(phase===1){
    path(trail,a,b,[[-12,3],[-6,2],[0,0]],p.b+'a3')
  }
  burst(hit,a,b,p,phase,5,-.53)
  target(c,a,b)
}
function bash(c){
  const {x,y,p,q,under,trail,flash,hit}=c
  const hx=x+13
  if(q<=1){
    arc(under,x+3,y,9+q*3,8,-1.36,2.62,p.m+'79',3)
    arc(trail,x+3,y,9+q*3,8,-1.17,2.1,p.b)
    trace(flash,[x+6,y+3],[hx,y+1],p,2)
    burst(hit,hx,y,p,q,5)
    // Distinguish the shield's movement from the hammer and treaded charge.
    switch(c.name){
      case '黑角':
        for(const k of [-1,1])path(trail,hx,y,[[k-5,-6],[k,-2],[k,2],[k-5,6]],k===1?p.w:p.b)
        break
      case '米格鲁':
        for(const d of [2,5])path(trail,hx,y,[[-d,-5],[3-d,0],[-d,5]],p.b)
        break
      case '卡缇':
        for(const k of [-1,1])mark(under,hx-3,y+k*(6+q),'snow',p)
        break
      case '推进之王':
        blade(under,x,y,p,16,-1.88,.86,3)
        for(let i=0;i<3;i++)chip(trail,hx-3+i*3,y+4-i*q,p)
        break
    }
    target(c,hx,y)
  }else spark(hit,hx,y,p,7,4,.1,true)
}
function bladeWard(c,kind){
  const {x,y,p,under,flash,trail,hit,q}=c
  if(q<3)radiant(c,x,y,q)
  const r=[5,8,10,9,8][q]
  const center=x+7
  if(kind==='steel'){
    // Noir Corne: overlapping ribs lock at the leading rim.
    patch(under,center,y,[[-2,-11],[8,-8],[10,4],[3,12],[-4,7]],p.m+'65')
    for(const k of [-1,0,1]){
      const a=center+7-Math.abs(k)*2,b=y+k*7
      const pts=[[0,-4],[4,-2],[4,1],[0,4],[-3,1],[-3,-2],[0,-4]]
      patch(trail,a,b,pts,p.m+'96')
      path(trail,a,b,pts,p.b)
    }
    for(const d of [-1,1]){
      path(trail,center,y,[[1,d*(r+2)],[6,d*(r-1)],[7,d*2],[7,0]],p.m,3)
      path(trail,center,y,[[0,d*r],[4,d*(r-2)],[6,d*3],[6,0]],p.b)
      path(trail,center,y,[[2,d*4],[6,d*2],[8,0]],p.w)
      mark(flash,center+5,y+d*(r-2),'shard',p)
    }
    if(q<=1)star(hit,center+6,y,p,4-q)
    else spark(hit,center+6,y,p,7+q,4,.3,true)
    target(c,center+6,y)
  }else{
    // Beagle: twin flanking panels and the aggro pulse from the central plate.
    for(const s of [-1,1])stampFill(under,x+s*r,y+1,p,5,Math.max(4,r-1))
    stampFill(trail,center+3,y+3,p,r*.58,r)
    path(flash,center+3,y+3,[[-3,0],[0,-2],[3,0]],p.w)
    path(flash,center+3,y+5,[[-3,0],[0,-2],[3,0]],p.b)
    if(q<3){
      arc(hit,center+1,y,11+q*3,6+q*2,-.87,1.72,p.b)
      spark(hit,center+6,y,p,6+q*3,7,.12,true)
    }
    target(c,center+3,y+3)
  }
}
function rover(c){
  if(!c.skill){
    bash(c)
    if(c.q<2)for(let i=0;i<3;i++)c.trail.line(c.x-8-i*3,c.y+2*i,c.x-3,c.y+2*i,c.p.b)
    return
  }
  const {x,y,p,q,under,trail,flash,hit}=c
  const length=[4,8,11,7,4][q]
  // The tracks overdrive. Twin jets go backwards and the hot ring turns once.
  for(const k of [-1,1]){
    const u=x-5,v=y+k*3
    patch(under,u,v,[[0,-2],[-length,-1],[-length-4,1],[-length+1,1],[-4,3],[0,1]],p.m+'d3')
    patch(under,u,v,[[0,-1],[-length-1,0],[0,1]],p.b)
    under.line(u,v,u-length*.7,v,p.w)
    chip(under,u-length-5,v+k,p,.8,k)
  }
  radiant(c,x,y,Math.min(q,2))
  const r=10+Math.min(q,2)
  for(let i=0;i<6;i++){
    const a=i*T/6+q*.44
    arc(under,x,y,r,r,a,.72,p.m+'a6',2)
    arc(under,x,y,r,r,a,.54,p.w)
    under.line(...polar(x,y,a,r),...polar(x,y,a,r+2),p.b,2)
  }
  mark(flash,x+6,y-5,'cog',p)
  const nose=x+12+Math.min(q,2)*3
  if(q<3){
    patch(trail,nose,y,[[-10,-5],[-3,-3],[1,0],[-4,4],[-10,5],[-6,0]],p.m)
    for(const k of [-1,1]){
      path(trail,nose,y,[[-11,k*5],[-6,k*3],[0,0]],SUN.b,2)
      path(trail,nose,y,[[-7,k*4],[-2,k*2],[0,0]],SUN.w)
    }
  }
  if(q===0)star(hit,nose,y,SUN,2)
  else burst(hit,x+18,y,SUN,q-1,5)
  target(c,x+18,y)
}
function yato(c){
  if(!c.skill){
    slash(c,15,-1.43,.86,false,COLD)
    if(c.q<2)blade(c.under,c.x,c.y,c.p,12,-1.72,.29,2)
    return
  }
  const {x,y,p,q,under,flash,trail}=c
  // Two signal lights rise along a common tether to one ally.
  if(q<=2){
    blade(under,x,y,p,11+q*2,1.35,5.84,3,.74)
    blade(trail,x,y,COLD,15+q,-1.69+q*.43,1.14,3,.83,q===2?'6c':'ff')
    arc(trail,x,y,12,7,.25,1.19,p.b)
    path(flash,x+6,y,[[-1,6],[2,-1],[4,-7]],p.w)
  }
  ribbon(c,c.source,[43,-4],q,'star')
  if(q<3)mark(trail,...fly(c.source,[43,-4],.04+.38*q,9),'shard',p)
}
function vanilla(c){
  if(!c.skill)return thrust(c,22)
  const {p,x,y,q,under,trail,flash}=c
  // A scalloped pennant unfurls from the signal line.
  const a=x-9,b=y-13-q
  path(under,a,b,[[0,21],[0,0]],p.b,2)
  const reach=[6,13,16,13,9][q]
  patch(under,a,b,[[0,0],[reach*.5,-1],[reach,1],[reach-3,4],[reach,8],[5,6],[0,8]],p.m)
  path(under,a,b,[[0,0],[reach*.5,-1],[reach,1]],p.w)
  path(under,a,b,[[1,5],[5,3],[reach-2,5]],p.b)
  mark(flash,a,b,'star',SUN)
  ribbon(c,[a+reach,b],[40,-8],q,'leaf2')
  if(q<=2)arc(trail,x,y+5,10+q,4,.04,2.1,p.b)
}
function plume(c){
  if(!c.skill){
    thrust(c,24)
    if(c.q<2)mark(c.under,c.x+5,c.y-6-c.q,'wing',c.p)
    return
  }
  const {p,x,y,q,trail,under}=c
  thrust(c,25,q<2?q:q-2)
  const rise=q<2?-1:1
  for(let i=0;i<3;i++){
    const cx=x+8+q*3-i*5,cy=y+rise*(4+i*2)
    if(q<4)mark(i===0?trail:under,cx,cy,'wing',{...p,m:'93748a',b:'ffeada'})
    path(under,cx,cy,[[-8,1],[-4,0],[1,0]],p.b+'97')
  }
}
function melantha(c){
  if(!c.skill){
    slash(c,16,-1.65,1.07,false)
    if(c.q<2)mark(c.trail,c.x+10,c.y-9-c.q,'petal',c.p)
    return
  }
  const {x,y,p,q,trail,under,flash}=c
  slash(c,22,-1.78,1.29)
  if(q<=2){
    mark(flash,...c.tip,'rose',p)
    blade(under,x,y,p,17+q*3,2.8,5.4,2.5,.81)
  }
  for(let i=0;i<7;i++){
    let a=-2.03+i*.59+q*.29
    mark(i%2?trail:under,...polar(x,y-2*q,a,14+(i%3)*3+q,11+q*1.7),i%2?'petal':'leaf2',p)
  }
}
function cardigan(c){
  if(!c.skill)return bash(c)
  const {x,y,p,q,under,trail,hit,flash}=c
  radiant(c,x,y,Math.min(q,2))
  const sweep=q*.75
  for(let i=0;i<4;i++){
    const pt=polar(x,y+2-3*q,sweep+i*PI/2,11+q*.6,5)
    mark(i%2?under:trail,...pt,i%2?'leaf':'plus',p)
  }
  const v=y-7-q*2
  halo(under,x,v,p,9)
  mark(hit,x,v,'plus',RENEW)
  star(flash,x+6,y+3-q,p,2)
  target(c,x,y)
}

function arrow(c,age,from,aim,winged=false,p=c.p){
  const {under,flash,trail,hit}=c
  const t=age===0?.21:age===1?.67:1
  const a=fly(from,aim,t),b=fly(from,aim,Math.max(0,t-.35))
  if(age<=2){
    trace(under,fly(from,aim,Math.max(0,t-.65)),a,p,3)
    trace(trail,b,a,p,1)
    const [x,y]=a
    patch(trail,x,y,[[-3,-2],[1,0],[-3,2],[-2,0]],p.b)
    trail.line(x-2,y,x+1,y,p.w)
    if(age>0){
      for(const s of [-1,1]){
        path(trail,...b,[[-1,s*2],[2,s*2],[4,0]],p.b)
        if(winged)path(trail,x,y,[[-2,0],[-7,s*4],[-11,s*4],[-8,s*2]],p.w)
      }
    }
    if(age===0)star(flash,...from,p,c.skill?3:2)
    if(c.name==='流星')mark(trail,x-3,y-2,'leaf',p)
    if(c.name==='安德切尔')arc(under,x-4,y,2,5,.43,T*.78,SUN.b)
    if(c.name==='巡林者')trace(under,[b[0]-4,b[1]+2],[b[0]+3,b[1]],p,1)
  }
  if(age>=2){
    burst(hit,...aim,p,age-2,winged?7:5,-.85)
    target(c,...aim)
  }
}
function archer(c){
  const {name,skill,under,trail,x,y,p,q}=c
  const twins=skill&&name==='巡林者',adnach=skill&&name==='安德切尔'
  const aim=[51,7]
  if(!twins||q<4)arrow(c,q,c.source,aim,adnach)
  if(twins&&q>=2)arrow(c,q-2,c.launch2?.tip||c.tip,aim,false,SUN)
  if(adnach){
    // Feathers trail from the arc behind the halo, only one arrow arrives.
    arc(under,x,y-10-q,9,3,.17,T*.89,SUN.w)
    for(const k of [-1,1]){
      mark(under,x-6+k*6,y-9-q,'wing',p)
      mark(trail,22+4*q,y+k*(4+q),'leaf',p)
    }
  }
}
function meteor(c){
  if(!c.skill)return archer(c)
  const {x,y,p,q,under,flash,trail,hit}=c
  const aims=[[40,-12],[49,-3],[53,8],[48,19],[38,27]]
  if(q<=1){
    arc(under,...c.source,8+q*5,12+q*6,-1.35,2.7,p.b)
    star(flash,...c.source,p,4-q)
  }
  for(let i=0;i<aims.length;i++){
    const to=aims[i], [u,v]=to
    if(q<=2){
      const t=[.29,.72,1][q],a=fly(c.source,to,t),b=fly(c.source,to,Math.max(0,t-.46))
      trace(trail,b,a,p,3)
      mark(trail,...a,'leaf',p)
      mark(under,...fly(c.source,to,Math.max(.07,t-.29)),'leaf2',p)
    }
    if(q>=2){
      // Cracked plates separate and leave a bright vertical fissure.
      target(c,u,v)
      const d=q-2
      for(const k of [-1,1]){
        patch(hit,u+k*d*2,v,[[k,-4],[k*4,-3],[k*3,2],[k,4],[0,1],[k,0],[0,-2]],'ad6841')
        path(hit,u+k*d*2,v,[[k,-4],[0,-2],[k,0],[0,1],[k,4]],p.w)
      }
      spark(hit,u,v,p,6+d*2,5,i*.48,d>0)
    }
  }
}
function vapor(c,n){
  const {under,trail,x,y,p}=c
  // Distinct backlit banks. Keep smoke away from the operator's eyes.
  for(let i=0;i<9;i++){
    const a=i*T/9
    const r=R(4+sin(i*12+n*PI*.5)*2)
    const [u,v]=polar(x,y+1,a+.21*n,11,8)
    under.circle(u,v,r+2,p.m+'3b').circle(u,v,r,p.m+'92')
    arc(under,u,v,r,r*.86,3.04+i/4,1.87,p.b+'be')
    if(i%2===0){
      const b=y+5+cos(a+n*1.57)*2
      arc(trail,u,b,4,2,2.72,2.13,p.b+'a4')
      trail.line(u-2,b,u+3,b,p.m+'74')
    }
  }
}
function jessica(c){
  const {p,q,skill,trail,source,flash,hit}=c
  if(skill)vapor(c,q)
  const aim=[51,8]
  if(q===0){
    const ink=skill?SUN:p
    patch(flash,...source,[[0,-2],[3,-1],[7,-4],[5,-1],[11,0],[5,1],[6,3],[1,1]],ink.b)
    flash.line(...source,source[0]+6,source[1],ink.w)
    trace(trail,fly(source,aim,.23),fly(source,aim,.72),ink,2)
  }
  if(q===1)trace(trail,fly(source,aim,.65),aim,skill?SUN:p,3)
  if(q>=1){
    burst(hit,...aim,skill?SUN:p,q-1,skill?7:4)
    target(c,...aim)
  }
}
function wheel(l,x,y,spin,r,p){
  // Four hand-shaped curved blades. At +90° this is exactly the same pose.
  for(let i=0;i<4;i++){
    const a=spin+i*PI*.5
    const pt=(shift,t)=>polar(x,y,a+shift,r*t)
    l.poly([pt(-.39,.21),pt(-.09,.76),pt(.20,1),pt(.19,.67),pt(.72,.42),pt(1.13,.15)],p.d)
    l.poly([pt(-.39,.21),pt(-.09,.76),pt(.20,1),pt(.12,.65),pt(.65,.39),pt(.8,.17)],p.b)
    stroke(l,[pt(-.35,.22),pt(-.09,.76),pt(.20,1)],p.w)
    stroke(l,[pt(.02,.56),pt(.19,.38),pt(.67,.26)],p.m)
  }
  l.circle(x,y,r*.29,p.d).circle(x,y,r*.19,p.b).px(x,y,p.w)
}
function shirayuki(c){
  const {p,under,trail,flash,hit,q,source,skill}=c
  const aim=[52,8]
  if(q<=1){
    const at=fly(source,aim,q===0?.22:.64,q===0?4:2)
    if(q===0)star(flash,...source,p,3)
    for(const k of [-1,1])path(under,...at,[[-13,k*2],[-6,k*3],[1,k*4]],p.b+'cf')
    wheel(trail,...at,.11+q*.45,skill?10:6,p)
  }else if(!skill){
    wheel(trail,...aim,.8,6,p)
    burst(hit,...aim,p,0,9)
    target(c,...aim)
  }else{
    const spin=(q-2)*PI/6
    wheel(trail,...aim,spin,12,p)
    for(let i=0;i<4;i++){
      arc(trail,...aim,13,13,i*PI/2+spin,.94,p.b)
      arc(hit,...aim,14+q-2,14+q-2,i*PI/2+spin-.36,.42,p.b+'b6')
      mark(hit,...polar(...aim,i*PI/2+spin,14),'snow',p)
    }
    // The 3-frame field is sampled independently at the struck target.
    target(c,...aim)
  }
}
function exusiai(c){
  const {p,q,x,y,tip,under,trail,hit,flash,skill}=c
  if(!skill){
    if(!q)trace(trail,tip,[35,8],p)
    if(q===1)trace(trail,[35,8],[51,8],p)
    if(q>=1){burst(hit,51,8,p,q-1,4);target(c,51,8)}
    return
  }
  // Five individual pulses, same aim. Off-axis filaments fade prior to the next bolt.
  const aim=[52,8],dy=[-2,2,1,-1,0][q]
  for(const side of [-1,1]){
    const u=x-4+side*4,v=y-5
    for(let i=0;i<4;i++){
      const a=[u,v+i*2]
      const b=[u+side*(8+i*2),v-10+i*3+(q%2)]
      trace(under,a,b,p,2)
      under.px(b[0]-side,b[1]+2,p.b)
    }
  }
  arc(under,x,y-13,10,3,0,T,SUN.w)
  const mid=fly(tip,aim,.52)
  mid[1]+=dy
  stroke(trail,[tip,mid,aim],p.m+'d3',3)
  stroke(trail,[tip,mid,aim],p.w)
  trace(under,[mid[0]-3,mid[1]+2],[aim[0]-3,aim[1]],p,1)
  patch(flash,...tip,[[0,-1],[3,-1],[9,-4+dy],[5,0],[9,3+dy],[2,1],[0,2]],p.b)
  star(flash,...tip,p,q%2?2:3)
  burst(hit,...aim,p,0,q===4?9:4+q%2,q*.74)
  target(c,...aim)
}
function healBloom(l,x,y,p,q,big=false){
  const r=(big?7:4)+q
  for(let i=0;i<5;i++)mark(l,...polar(x,y-q*2,i*T/5+q*.65,r,r*.74),'petal',p)
  if(big){
    l.line(x-3,y-q*2,x+3,y-q*2,p.b,2)
    l.line(x,y-q*2-3,x,y-q*2+3,p.b,2)
    l.line(x-2,y-q*2,x+2,y-q*2,p.w)
    l.line(x,y-q*2-2,x,y-q*2+2,p.w)
  }else mark(l,x,y-q*2,'plus',p)
  arc(l,x,y+4-q,r,2,.14,2.85,p.b)
}
function hibiscus(c){
  const {p,q,under,trail,flash,hit,source,skill}=c
  const aim=[44,7]
  if(q<=1){
    star(flash,...source,p,skill?3:2)
    stream(trail,...source,...aim,p,1-q*.8,'leaf',8,7)
    if(skill){
      stream(under,...source,...aim,p,q*.5,'petal',7,-3)
      stroke(under,Array.from({length:12},(_,i)=>fly(source,aim,i/11,7)),p.b+'9c')
      mark(trail,...fly(source,aim,.53+q*.47,7),'petal',p)
    }
  }
  if(q>=1){
    halo(under,...aim,p,(skill?10:6)+q,1)
    healBloom(hit,...aim,p,q-1,skill)
    target(c,...aim)
  }
}
function owl(c){
  const {p,q,under,trail,flash,hit,source,skill,x,y}=c
  // Branched ECG traces have distinct landing positions, one per ally.
  const ends=[[53,8],[43,-7],[43,23]]
  const joint=[29,8]
  for(let i=0;i<3;i++){
    const [u,v]=ends[i], delta=i===0?1:i===1?-1:1
    if(q<2){
      stroke(under,[source,joint,[u-7,v],[u,v]],p.m+'ae',3)
      stroke(trail,[source,joint,[u-7,v],[u-5,v-2*delta],[u-3,v+3*delta],[u-1,v],[u,v]],p.b)
      mark(trail,...(q===0?fly(joint,[u,v],.49):[u,v]),'star',p)
    }
    if(q>=1){
      const r=skill?6+q:4+q
      arc(hit,u,v+2,r,3,1.7*q,T*.81,p.b)
      mark(hit,u,v-q,'plus',p)
      if(skill){
        path(hit,u,v,[[-4,-5-q],[-6,-5-q],[-6,-2-q]],p.w)
        path(hit,u,v,[[4,4-q],[6,4-q],[6,1-q]],p.w)
      }
      target(c,u,v)
    }
  }
  if(skill){
    for(const d of [-1,1]){
      mark(under,x+8*d,y-9-q,'wing',p)
      path(under,x,y,[[-10*d,3-q],[-15*d,-5-q],[-7*d,-11-q]],p.m+'b4')
    }
    star(flash,...source,p,3)
  }
}

function arts(c,key,area=false){
  const {trail,hit,flash,under,p,source,skill,q}=c
  const aim=[area?40:49,8]
  if(q<=1){
    const u=q===0?.4:1, a=fly(source,aim,u,3), b=fly(source,aim,u-.29,3)
    trace(under,b,a,p,5)
    trace(trail,b,a,p,3)
    halo(under,...a,p,6)
    orb(trail,...a,p,skill?4:3)
    mark(trail,...a,key,p)
    if(!q)star(flash,...source,p,2)
  }
  if(q>=1){
    target(c,...aim)
    burst(hit,...aim,p,q-1,area?8:5)
    if(area){
      const r=Math.min(15,8+q*3)
      arc(hit,aim[0],aim[1]+4,r,r*.47,q*.5,4.7,p.b,1)
      arc(under,aim[0],aim[1]+4,r-1,r*.45,q*.5+1,4.5,p.m+'6e',2)
    }
  }
  return aim
}
function twelve(c){
  const {p,x,y,under,trail,hit,q,skill}=c
  const [u,v]=arts(c,'scale',true)
  // A broken orbit and molten fragments fold into the blast crater.
  if(skill){
    if(!q)arc(trail,...fly(c.source,[u,v],.4,3),8,3,.43,T*.77,SUN.w)
    for(let i=0;i<3;i++){
      const a=i*T/3+q*.76
      arc(under,x,y-1,12,12,a,1.51,p.b)
      mark(trail,...polar(x,y-1,a,13),'scale',p)
    }
  }
  if(q>=1){
    for(let i=0;i<6;i++){
      const a=i*PI/3+q*.33
      const e=polar(u,v+2,a,8+q,5+q)
      const b=polar(u,v+2,a,13+q*.5,8+q)
      trace(hit,e,b,p,2)
      mark(hit,...b,'shard',p)
    }
  }
}
function lava(c){
  const {p,x,y,under,trail,hit,q,skill}=c
  const [u,v]=arts(c,'flame',true)
  if(skill){
    path(under,x,y,[[7,-8-q],[4,-2-q],[6,2-q]],p.m)
    for(let i=0;i<3;i++){
      const a=i*T/3+q*.66
      mark(under,...polar(x,y-9,a,12,5),'flame',p)
    }
  }
  if(q>=1){
    for(let i=-2;i<=2;i++){
      const h=([9,13,21,16,11][i+2])*(skill?1:.71)*(q>2?.56:1)
      const b=u+i*5, a=v+5-Math.abs(i)
      patch(hit,b,a,[[-3,0],[-2,-h*.39],[i*2,-h],[3,0]],p.d)
      patch(hit,b,a,[[-1,0],[-2,-h*.39],[i*2,-h],[1,-h*.3]],p.m)
      path(hit,b,a,[[-1,0],[0,-3],[i-1,-h*.67]],p.b)
      mark(trail,b+i,a-h-q*2,'ember',p)
      if(q===2)star(hit,b-1,a-3,p,2)
    }
  }
}
function catEye(l,x,y,p,size){
  const r=size
  patch(l,x,y,[[-r,0],[-r*.5,-r*.37],[0,-r*.51],[r*.53,-r*.35],[r,0],[r*.48,r*.27],[0,r*.45],[-r*.46,r*.28]],p.d)
  path(l,x,y,[[-r,0],[-r*.52,-r*.34],[0,-r*.51],[r*.53,-r*.36],[r,0]],p.b)
  path(l,x,y,[[-r,0],[-r*.5,r*.27],[0,r*.45],[r*.44,r*.27],[r,0]],p.m)
  l.circle(x,y,r*.32,p.b)
  patch(l,x,y,[[0,-r*.4],[1,0],[0,r*.34],[-1,0]],p.d)
  l.px(x+2,y-1,p.w)
}
function haze(c){
  const {p,q,x,y,under,trail,hit,skill}=c
  const [u,v]=arts(c,'ember')
  if(!skill)return
  catEye(under,x,y-14-q,p,10+(q%2))
  if(q<3){
    blade(trail,u,v,p,10+q,.6+q*.85,3.2+q*.85,2,.76)
    blade(trail,u,v,p,9+q,3.6+q*.85,6.2+q*.85,2,.76)
  }
  if(q>=1)catEye(hit,u,v,p,7-q)
}
function tarot(l,x,y,p,flip){
  const w=flip?2:4
  patch(l,x,y,[[-w,-5],[w,-6],[w,5],[-w,6]],p.d)
  path(l,x,y,[[-w,-5],[w,-6],[w,5],[-w,6],[-w,-5]],p.b)
  l.line(x-w+1,y-3,x+w-1,y-4,SUN.b)
  l.line(x-w+1,y+4,x+w-1,y+3,SUN.b)
  mark(l,x,y,'scale',p)
}
function gitano(c){
  if(!c.skill){arts(c,'star',true);return}
  const {p,x,y,q,under,flash,trail,hit}=c
  const ends=[[27,1],[49,-9],[47,19],[28,24]]
  arc(under,x,y-12,12,4,q*.7,T*.85,p.b)
  mark(flash,...c.tip,'star',p)
  for(let i=0;i<ends.length;i++){
    const [u,v]=ends[i]
    const a=fly([x+4,y-9],ends[i],Math.min(1,(q+1)*.36),10)
    if(q<=2){
      tarot(trail,...a,p,(q+i)%2)
      halo(under,...a,p,8,1)
    }
    if(q>=2){
      const rise=5+(q-2)*5
      arc(hit,u,v+5,6+q,3,q*.7,T*.9,p.b)
      trace(hit,[u-2,v+4],[u+2,v-rise],p,3)
      star(hit,u,v,p,3)
      target(c,u,v)
    }
  }
}
function burn(l,x,y,p,h,drift){
  // Ragged tongues share a flame bed but change silhouette at every phase.
  const s=drift
  patch(l,x,y,[[-5,0],[-4,-h*.6],[-2,-h*.4],[s-1,-h*.86],[s+3,-h],[s+1,-h*.7],[3,-h*.4],[5,-h*.65],[4,0]],p.m)
  patch(l,x,y,[[-3,0],[-1,-h*.45],[s,-h*.67],[2,-h*.35],[3,0]],p.b)
  patch(l,x,y,[[-1,0],[1,-h*.35],[2,0]],p.w)
}
function ifrit(c){
  const {p,under,trail,flash,hit,source,tip,q,skill,hold,f}=c
  if(!skill&&!hold){
    const end=q===0?45:76
    if(q<=1) {
      trace(trail,source,[end,8],p,6)
      for(let i=24;i<end-2;i+=9)mark(trail,i,6+R(sin(i+q)*2),'flame',p)
      star(flash,...source,p,4)
    }
    if(q>=1){
      for(let u=27;u<=75;u+=16){mark(hit,u,9,'ember',p);target(c,u,9)}
    }
    return
  }
  const k=hold?f:q
  const n=hold?9:[4,7,9,9,9][q]
  const end=18+n*6
  halo(under,...tip,p,7)
  if(!hold){
    star(flash,...tip,p,4)
    trace(trail,tip,[end-3,11],p,3)
  }
  under.line(17,13,end,13,p.d+'bf',6)
  trail.line(17,13,end,13,p.m,3)
  for(let i=0;i<n;i++){
    const u=20+i*6
    const h=[9,14,10,17,11,13,19][(i*3+k)%7]
    burn(trail,u,13,p,h,2+cos(i*.5+k)*2)
    if((i+k)%3===1)mark(under,u+3,9-h,'ember',p)
    if((i+k)%2===0)hit.line(u-2,13,u+2,13,p.w)
  }
  // Temper the final lick at the edge of the sheet, keep its full width on y.
  if(n===9){
    burn(trail,73,13,p,[7,11,13,8][k%4],2)
    trail.px(79,13,p.b)
  }
  target(c,n===9?75:end-3,10)
}
function volcano(c){
  if(!c.skill){arts(c,'flame');return}
  const {p,x,y,q,under,flash,trail,hit}=c
  const ends=[[-20,19],[33,-13],[40,24]]
  if(q<=2){
    for(let i=0;i<4;i++)burn(under,x-7+i*5,y+5,p,7+q*3+((i+q)%2)*8,i-2)
    star(flash,...c.tip,p,4-q)
  }
  for(let i=0;i<ends.length;i++){
    const aim=ends[i]
    const source=[x,y-6]
    const t=Math.min(1,(q+1)/3)
    if(q<=2){
      const at=fly(source,aim,t,15+i*2)
      const b=fly(source,aim,Math.max(.06,t-.25),15+i*2)
      trace(under,b,at,p,5)
      trace(trail,b,at,p,3)
      orb(trail,...at,p,3)
      mark(trail,b[0]-1,b[1]-1,'ember',p)
    }
    if(q>=2){
      target(c,...aim)
      const [u,v]=aim
      burst(hit,u,v,p,q-2,7,.77)
      if(q===3)burn(hit,u,v+3,p,13,i-1)
      arc(hit,u,v+4,6+q,3+q*.3,.22,T*.87,p.b)
    }
  }
}
function gravity(c){
  if(!c.skill){arts(c,'scale');return}
  const {x,y,p,q,trail,flash,hit,under}=c
  const ends=[[-19,12],[-10,-13],[24,-15],[42,4],[27,28]]
  for(let i=0;i<ends.length;i++){
    const [u,v]=ends[i], sign=i%2?-1:1
    const from=[x+sign*4,y-6]
    if(q<=2){
      const t=(q+1)/3
      const a=fly(from,[u,v],t,sign*4)
      const b=fly(from,[u,v],t-.27,sign*4)
      trace(under,b,a,p,3)
      mark(trail,...a,'scale',p)
    }
    if(q>=2){
      target(c,u,v)
      const r=4+q
      arc(hit,u,v+4,r,3,q*.75,T*.85,p.b)
      arc(hit,u,v+3-q,r-2,2,q*.75+2,T*.68,p.w)
      for(let j=0;j<3;j++){
        const h=u+sign*(j-1)*5
        hit.line(h,v+2,h,v-2-(q-2)*3-j,p.m+'96')
        hit.px(h,v-2-(q-2)*3-j,p.w)
      }
      patch(hit,u,v-q,[[-4,-2],[0,-5],[4,-2],[3,2],[0,3],[-4,2]],p.d)
      path(hit,u,v-q,[[-4,-2],[0,-5],[1,-2],[-2,1],[-4,-2]],'9d80ac')
      hit.line(u+2,v-q-2,u+3,v-q-2,p.w)
      arc(hit,u,v-q,6,2,.23,2.85,COLD.b)
    }
  }
  arc(under,x,y,12+q,7,q*.63,T*.81,p.m)
  star(flash,...c.tip,p,3)
}

function gravelField(c,level){
  const {p,x,y,under,trail,flash}=c
  const r=12+Math.min(3,level)
  const n=4*level
  halo(under,x,y,p,r,1)
  // Lose exactly a quarter of the orbit at each one-second tick.
  for(let i=0;i<n;i++){
    const a=-PI*.5+i*T/16+.03
    arc(i%2?trail:under,x,y,r,r*.93,a,T/16-.06,p.m,2)
    arc(trail,x,y,r,r*.93,a,T/16-.08,p.b)
    if(i%3===0)mark(trail,...polar(x,y,a,r,r*.93),'shard',p)
  }
  for(let i=0;i<level;i++){
    const a=.47+i*PI*.5
    const [u,v]=polar(x,y,a,r-3,r-3)
    patch(under,u,v,[[-4,-1],[-2,-5],[2,-5],[4,-1],[2,3],[-2,3]],p.b+'76')
    star(flash,u,v,p,2)
  }
}
function gravel(c){
  if(!c.skill){
    slash(c,13,-1.24,.99,false)
    if(c.q===0)trace(c.under,[c.x+6,c.y+6],[c.x+15,c.y-5],c.p,2)
    return
  }
  const {p,q,x,y,hit}=c
  gravelField(c,Math.min(4,q+2))
  if(q<3)spark(hit,x,y,p,16+q*2,9,q*.33)
  target(c,x,y)
}
function zima(c){
  if(!c.skill)return slash(c,16,-1.47,1.25)
  const {x,y,p,under,hit,flash,trail,q}=c
  const r=11+q*5
  // Allied aura expands behind the bearer, never a damage explosion.
  for(const dir of [-1,1]){
    const a=dir<0?PI-.77:-.77
    arc(under,x,y-2,r,r*.83,a,1.54,p.m+'c9',3)
    arc(trail,x,y-2,r,r*.83,a,1.54,p.b)
    arc(trail,x,y-2,r-4,(r-4)*.83,a+.25,.91,p.w)
    for(let i=-1;i<=1;i++){
      const at=polar(x,y-2,a+.77+i*.47,r+1,(r+1)*.83)
      chip(hit,...at,p,1,dir)
    }
    path(under,x,y,[[dir*4,-8],[dir*7,-15-q],[dir*10,-13-q],[dir*14,-19-q]],p.b,2)
    target(c,x+dir*r,y-2)
  }
  if(q<3){
    star(flash,...c.tip,p,3)
    path(flash,x,y,[[0,-11-q],[-3,-14-q],[3,-13-q],[0,-11-q]],p.w)
  }
}
function texas(c){
  if(!c.skill){
    slash(c,16,-1.27,1.22,false,COLD)
    if(c.q<2)blade(c.trail,c.x+3,c.y+5,SUN,11,.66,-1.65,2)
    return
  }
  const {p,x,y,q,under,flash,trail,hit}=c
  const phase=q>=2?q-2:q
  const shade=q<2?p:SUN
  const offsets=q<2?[[-23,3],[-12,-10],[1,-17],[17,-10],[26,4],[11,15],[-9,16]]:[[-24,-4],[-15,10],[-3,-13],[10,-15],[23,-5],[20,9],[3,17]]
  // Two rain strikes move as a unit. Behind-the-caster blades are drawn under.
  for(const [dx,dy] of offsets){
    const u=x+dx,v=y+dy
    const layer=dy<-4?under:trail
    if(phase<2){
      const tip=phase===0?v-4:v
      const top=tip-(phase===0?21:12)
      const offset=phase===0?5:2
      patch(layer,u,tip,[[0,0],[offset-2,top-tip+3],[offset,top-tip],[offset+2,top-tip+3]],shade.m)
      layer.line(u,tip,u+offset,top+1,shade.w)
      layer.line(u+offset-4,top+3,u+offset+3,top+3,shade.b)
      layer.line(u+offset,top+2,u+offset+1,top-1,shade.b)
      halo(under,u,v,shade,6)
    }
    if(phase===0)star(hit,u,v,shade,2)
    else if(phase===1){
      burst(hit,u,v,shade,0,4,.64)
      arc(hit,u,v+1,6,2,.42,4.8,shade.b)
    }else spark(hit,u,v,shade,6,4,.35,true)
    target(c,u,v)
  }
  if(phase<2){
    arc(under,x,y+3,26+phase*3,17+phase*2,0,T,shade.m+'8e',2)
    star(flash,...c.tip,shade,3-phase)
  }
}
function franka(c){
  if(!c.skill)return thrust(c,20)
  const {p,under,trail,hit,x,y,q}=c
  thrust(c,26)
  if(q<3){
    const a=x+25
    trace(under,[x+6,y+4],[a+7+q*2,y-3],p,5)
    trail.line(x+6,y+3,a+7+q*2,y-3,p.w)
    for(let i=0;i<3;i++){
      const u=x+11+i*5+q*2
      mark(trail,u,y-4-i-q,'flame',p)
      mark(hit,a+4+i*3,y+5-i*4-q,'ember',p)
    }
  }
}
function indra(c){
  const {p,x,y,q,under,trail,hit,flash,skill}=c
  const aim=[x+16,y-2]
  if(!skill){
    trace(trail,[x+6,y+2],aim,p,2)
    burst(hit,...aim,p,q,5,.77)
    target(c,...aim)
    return
  }
  if(q<=2){
    // Parallel claw fronts share one damage center.
    for(let j=0;j<3;j++){
      const u=x+9+j*4+q,v=y+4
      patch(trail,u,v,[[-2,6],[0,-3],[8,-16],[4,-4]],p.m)
      path(trail,u,v,[[-2,6],[2,-4],[8,-16]],p.b,2)
      path(trail,u,v,[[-2,6],[1,-3],[8,-16]],p.w)
    }
    burst(hit,...aim,p,q,7)
  }
  if(q>=1){
    const a=fly(aim,[x,y+2],(q-1)/3,-7)
    const b=fly(aim,[x,y+2],Math.max(0,(q-2)/3),-7)
    trace(under,b,a,RENEW,2)
    mark(trail,...a,'leaf',RENEW)
    if(q>=3)mark(flash,x,y-1-(q-3)*6,'plus',RENEW)
  }
  target(c,...aim)
}
function wolf(l,x,y,p,s){
  const patchAt=(pts,ink)=>patch(l,x,y,pts.map(([a,b])=>[a,b*s]),ink)
  patchAt([[-12,4],[-8,-2],[-9,-7],[-2,-4],[0,-6],[2,-2],[8,0],[6,3],[1,3],[4,5],[-2,5],[-6,3]],p.d)
  patchAt([[-11,1],[-7,-4],[-8,-7],[-1,-3],[3,-2],[6,0],[0,0],[-4,-2],[-6,0]],p.b)
  patchAt([[-8,2],[-4,1],[-2,3],[4,2],[3,4],[-2,5]],p.m)
  l.line(x-2,y-s,x+1,y,SUN.b)
  l.px(x+6,y+s,p.w).line(x+2,y+3*s,x+4,y+2*s,p.w)
}
function lappland(c){
  if(!c.skill){
    slash(c,16,1.43,-1.1,false)
    if(c.q<2)blade(c.under,c.x-1,c.y-3,c.p,18,-1.22,.52,2)
    return
  }
  const {p,x,y,q,under,trail,hit,flash}=c
  for(const s of [-1,1]){
    const ink=s>0?p:{d:'534f7b',m:'a4afc3',b:'fffefa',w:'fcffff'}
    const aim=[37,8+s*12]
    const [u,v]=fly([x+9,y+3*s],aim,Math.min(1,q*.46+.16),-s*2)
    if(q<=2){
      blade(under,x+2,y+2*s,ink,14+q*3,-1.3*s,.65*s,3.4)
      trace(under,[x+4,y+s*2],[u,v],ink,4)
      wolf(trail,u,v,ink,1)
      if(q===0)star(flash,...c.tip,ink,3)
    }
    if(q>=2){
      burst(hit,...aim,ink,q-2,6,q)
      target(c,...aim)
    }
  }
}
function siege(c){
  if(!c.skill)return bash(c)
  const {p,under,trail,flash,hit,x,y,q}=c
  const [u,v]=c.source
  if(!q){
    blade(under,x,y,p,19,-2.17,.55,5)
    blade(trail,x,y,p,16,-1.68,.69,3)
    star(flash,u,v,p,4)
  }
  const r=[8,16,22,23,24][q]
  arc(under,u,v,r,r*.51,q*.26,T*.95,p.m+'c7',3)
  arc(hit,u,v,r,r*.51,q*.26,T*.82,p.w)
  if(q<=2)burst(hit,u,v,p,q,9)
  for(let i=0;i<9;i++){
    const a=i*T/9
    const [bx,by]=polar(u,v,a,r,r*.51)
    const h=[5,9,11,7,2][q]*(i%2===0?1:.7)
    const l=i>=5?under:trail
    patch(l,bx,by,[[-3,0],[cos(a)*h,-h],[2,0]],p.m)
    path(l,bx,by,[[-1,0],[cos(a)*h,-h]],p.b)
    if(q===2||q===3)chip(l,bx,by-h-2,p)
  }
  if(q>=1)mark(flash,x-5,y-q*3,'star',p)
  target(c,u,v)
}

function sustained(c){
  const {p,f,x,y,tip:[u,v],name,under,flash,trail}=c
  const a=f*PI/2, h=[0,1,2,1][f]
  switch(name){
    case 'Castle-3':
      for(const i of [-1,1]){
        path(under,x,y,[[-6,i*3],[-10-h,i*3],[-13-h,i*4]],p.b)
        mark(under,x-9-h,y+i*3,'ember',p)
      }
      mark(flash,x+6,y-3+h,'cog',p)
      break
    case '夜刀':
      blade(under,x,y,COLD,11,2.43+a,5.17+a,2,.84)
      path(flash,u,v,[[-4,-2],[0,0],[-1,4]],p.b)
      break
    case '黑角':
      for(const k of [-1,1])path(trail,x,y,[[9,k*9],[12,k*6],[12,0]],p.b)
      mark(flash,x+11,y+3*h-3,'scale',p)
      break
    case '12F':
      for(let i=0;i<3;i++){
        const s=i*T/3+a
        arc(under,u,v,6,5,s,1.02,p.b)
        mark(trail,...polar(u,v,s,6,5),'shard',p)
      }
      break
    case '香草':
      patch(under,x-7,y-11,[[0,0],[9,1-h],[6,3],[8,5],[0,4]],p.b)
      under.line(x-7,y-12,x-7,y+4,p.w)
      mark(flash,u,v,'leaf',SUN)
      break
    case '翎羽':
      mark(under,x-9,y-6-h,'wing',p)
      path(flash,u,v,[[-5,0],[-2,1],[1,-1]],p.w)
      break
    case '玫兰莎':
      for(const k of [-1,1])mark(under,...polar(x,y,a+k*PI/2,11,10),'petal',p)
      mark(flash,u,v,'rose',p)
      break
    case '米格鲁':
      stampFill(trail,x+9,y+3,p,4,6)
      star(flash,x+8,y+2-h,p,1)
      break
    case '安德切尔':
      arc(under,x,y-11-h,7,2,0,T,SUN.b)
      mark(under,x-8,y-5,'wing',p)
      star(flash,u,v,p,1+h)
      break
    case '炎熔':
      for(let j=0;j<3;j++)mark(under,...polar(x,y-8,a+j*T/3,9,6),'ember',p)
      mark(flash,u,v,'flame',p)
      break
    case '芙蓉':
      for(const k of [-1,1])mark(under,...polar(x,y,k*PI/2+a,11,8),'leaf2',p)
      mark(flash,u,v,'petal',p)
      break
    case '夜烟':
      catEye(under,x,y-12-h,p,7)
      mark(flash,u,v,'ember',p)
      break
    case '远山':
      for(const k of [-1,1])tarot(under,x+k*11,y-5-h,p,f%2)
      orb(flash,u,v,COLD,2)
      break
    case '杰西卡':vapor(c,f);break
    case '白雪':
      mark(under,x-9,y-3-2*f,'snow',p)
      mark(flash,u,v,'shard',p)
      break
    case '砾':gravelField(c,4-f);break
    case '白面鸮':
      arc(under,x,y-2,11,10,a,2.73,p.b)
      arc(under,x,y-2,11,10,a+PI,2.73,p.b)
      mark(flash,u,v,'plus',p)
      break
    case '凛冬':
      for(const d of [-1,1])path(under,x,y,[[d*7,-3],[d*11,-6-h],[d*8,-5-h],[d*10,-9-h]],p.b,2)
      star(flash,u,v,p,2)
      break
    case '芙兰卡':
      mark(flash,u,v,'flame',p)
      for(let i=0;i<3;i++)flash.px(u+i-1,v-3-h-i,p.w)
      break
    case '因陀罗':
      for(let i=0;i<3;i++)mark(flash,u+i*3-3,v-h+i,'claw',p)
      arc(under,x,y+6,10,3,a,3.27,RENEW.b)
      break
    case '拉普兰德':
      wolf(under,x-6,y-7-h,p,1)
      star(flash,u,v,p,2)
      break
    case '能天使':
      arc(under,x,y-12,8,2,0,T,SUN.w)
      for(const side of [-1,1])for(let j=0;j<3;j++)trace(under,[x+side*5,y-4+j*2],[x+side*(10+h+j),y-10+j*3],p,2)
      break
    case '伊芙利特':ifrit(c);break
    case '艾雅法拉':
      burn(under,x-7,y+4,p,9+3*h,-3)
      burn(under,x+7,y+4,p,15-3*h,3)
      mark(flash,u,v,'ember',p)
      for(let i=0;i<4;i++)mark(under,...polar(x,y-9-f*2,.7*i+f,10,8),'ember',p)
      break
    case '安洁莉娜':
      for(let i=0;i<3;i++){
        const [a,b]=polar(x,y-2,f*PI*.5+i*T/3,13,8)
        mark(under,a,b,'scale',p)
        under.line(a,b+2,a,b+7,p.b+'94')
      }
      mark(flash,u,v,'star',SUN)
      break
    default:star(flash,u,v,p,1+h)
  }
}
const recipes={
  'Castle-3':rover,夜刀:yato,黑角:c=>c.skill?bladeWard(c,'steel'):bash(c),
  巡林者:archer,'12F':twelve,香草:vanilla,翎羽:plume,玫兰莎:melantha,卡缇:cardigan,
  米格鲁:c=>c.skill?bladeWard(c,'gold'):bash(c),安德切尔:archer,炎熔:lava,芙蓉:hibiscus,
  夜烟:haze,远山:gitano,杰西卡:jessica,流星:meteor,白雪:shirayuki,砾:gravel,白面鸮:owl,
  凛冬:zima,德克萨斯:texas,芙兰卡:franka,因陀罗:indra,拉普兰德:lappland,
  能天使:exusiai,推进之王:siege,伊芙利特:ifrit,艾雅法拉:volcano,安洁莉娜:gravity
}
module.exports=function fx(ctx){
  const {move,name,f,tip,under,flash,trail,hit}=ctx
  if(!['attack','skill','hold','ready','tired'].includes(move))return {}
  if(!recipes[name])return require('./expedition-fx')(ctx)
  const p=palettes[name],skill=move==='skill',hold=move==='hold'
  const c={...ctx,x:7,y:8,p,skill,hold,q:f-3,source:ctx.launch?.tip||tip,targets:[]}
  if(move==='tired'){
    // Gitano loses the fan of cards and puts out the last sparks.
    if(name==='远山'&&f<2){
      tarot(under,0,7+f*5,{...p,b:'aaaac7',m:'656590'},true)
      path(flash,...tip,[[-1,0],[0,3],[2,5+f]],'98a1cbaa')
      if(f===1)soften(under,.34)
    }
  }else if(move==='ready'){
    if(name==='推进之王')mark(flash,...tip,'star',p)
    else star(flash,...tip,p,f+1)
    halo(under,...tip,p,f+3,1)
    if(!f)flash.px(tip[0]-1,tip[1]-1,p.w)
  }else if(hold){
    sustained(c)
  }else if(f<3){
    if(f||skill)lightUp(c)
  }else{
    recipes[name](c)
    if(skill&&f>=6&&!['能天使','白雪','伊芙利特','巡林者','砾'].includes(name)){
      // Fade the sample hit. A sustained condition has its own animation.
      const gain=f===6?.73:.36
      for(const layer of [under,flash,trail,hit])soften(layer,gain)
    }
  }
  return {impact:c.impact,targets:c.targets}
}
module.exports.burn=burn
