// Dedicated single pixel details for the 31x32 cels. Tiny combat sprites use the coarser ink alone.
'use strict'
const styles={
 '银灰':['#69bffa','#bdfcff','#435cce'],'雷蛇':['#54dcf8','#d8deff','#8a6eff'],
 '芬':['#fcaa44','#fff6ae','#e66230'],'克洛丝':['#ffac37','#ffee96','#c2652f'],
 '梓兰':['#d09bff','#ffe7ff','#8057df'],'阿消':['#4ab8fc','#caffff','#217aef'],
 '杜林':['#df97fc','#ffec96','#952ee8'],'Lancet-2':['#5bdfa5','#daffac','#339fa1']
}
const round=Math.round
function ray(layer,x,y,r,a,c){
  const v=a*Math.PI/180
  const x1=round(x+Math.cos(v)*r),y1=round(y+Math.sin(v)*r)
  layer.line(x,y,x1,y1,c);return [x1,y1]
}
function glint(layer,x,y,r,c){
  layer.line(x-r,y,x+r,y,c).line(x,y-r-1,x,y+r+1,c).px(x,y,'#ffffff')
}
function path(l,p,c,w=1){for(let i=1;i<p.length;i++)l.line(...p[i-1],...p[i],c,w)}
function tooth(l,x,y,dx,dy,light,dark){
  l.poly([[x,y],[x+dx,y+dy],[x+round(dx*.55),y+round(dy*.55)+2]],dark)
  l.line(x,y,x+dx,y+dy,light)
}
function halo(l,x,y,c){
  l.circle(x,y,7,c+'25').circle(x,y,5,c+'60').circle(x,y,3,c+'9b')
}
module.exports=function accents({name,move,f,tip:[u,v],draw,impact}){
 if(!['skill','attack','ready','hold','tired'].includes(move))return
 let {under,flash,trail,hit}=draw
 const [mid,hi,low]=styles[name], big=move==='skill'
 if(move==='ready'||move==='hold'){
   halo(under,u,v,mid)
   if(f%2===1)glint(flash,u,v,1,hi)
   return
 }
 if(move==='tired'){
   if(f<2)path(flash,[[u+2,v],[u+4,v-2],[u+3,v-5],[u+5,v-7]],'#bdb7dca8')
   return
 }
 if(f===2 || f===3||name==='克洛丝'&&big&&f===5) {
    halo(under,u,v,mid)
    const v0=big?6:3
    if(f===2){
      for(let i=0;i<4;i++)ray(flash,u+[2,-1,3,1][i],v+[1,2,-4,-1][i],v0-i,27+i*94,hi+'ca')
    }else{
      tooth(flash,u,v,u>30?7:4,-2,'#ffffff',hi)
      glint(flash,u,v,big?3:2,hi)
    }
 }
 if(!big)return
 const n=f-3
 if(n>=0&&n<3){
   if(name==='银灰'){
     let reach=[54,90,94][n],a=17,b=15
     for(const [deg,push,sz] of [[-42,-16,8],[-28,2,10],[26,1,5],[37,-2,13],[44,-11,5],[-16,-35,6],[15,-23,9]]){
       let theta=(deg+n*2)*Math.PI/180, x=round(a+(reach+push)*Math.cos(theta)),y=round(b+(reach+push)*Math.sin(theta))
       let sign=deg<0?-1:1
       trail.poly([[x,y],[x+sz,y-sign*5],[x+sz-2,y+sign],[x+3,y+2*sign]],low)
       tooth(trail,x,y,sz,-5*sign,hi,mid)
       trail.px(x+sz-2,y-4*sign,'#ffffff')
     }
     if(n===1)glint(trail,a+reach-4,b-19,4,'#bdffff')
     tooth(trail,44,17,16+n*3,-4,hi,mid)
     tooth(trail,40,22,11+n*2,3,hi,mid)
   }else if(name==='雷蛇'){
     const dir=n%2?-1:1
     const jag=[[u,v],[42,18+dir*3],[51,18-dir*3],[54,20+dir*5],[63,17-dir*2],[69,18+dir],[80,17]]
     path(under,jag,'#9c73ff66',8);path(trail,jag,'#40aff3',3);path(trail,jag,'#f5fbff')
     path(trail,[[51,18-dir*3],[58,17-dir*8],[64,18-dir*6],[72,17-dir*11]],'#7fffff')
     tooth(trail,68,18+dir*8,8,-3*dir,hi,mid)
   }else if(name==='芬'){
     const a=13+n*5
     path(under,[[a,7],[a+8,-4],[a+21,-12],[a+32,-13],[a+42,-10],[a+54,-4]],'#eba049b0',2)
     path(trail,[[a+4,0],[a+13,-6],[a+20,-8],[a+35,-7]],hi)
     glint(trail,a+12,-8,2,hi);glint(trail,a+36,-13,1,mid)
   }else if(name==='克洛丝'){
     const a=[30,47,77][n]
     tooth(trail,a,23,14,-2,hi,mid)
     path(under,[[a-12,25],[a-8,23],[a,24],[a+4,24]],'#ffc975ae')
     trail.px(a-6,19,hi).px(a+5,25,mid)
   }else if(name==='梓兰'){
     const x=round([u+9,74,74][n]),y=n===0?v:16
     tooth(trail,x-8,y+3,14,-4,hi,mid)
     tooth(trail,x-11,y-4,8,0,mid,low)
     trail.line(x+1,y-2,x+5,y+1,'#fff6ff').line(x+1,y+4,x+5,y+1,hi)
     glint(under,x-6,y-6,1,hi)
   }else if(name==='阿消'){
     let end=n===0?round(u+(80-u)*.62):80
     path(trail,[[u+3,v],[u+9,v+1],[end-9,v-1],[end-3,v],[end,v-3]],hi)
     for(let i=0;i<7;i++){
       let x=end-18+3*i+(n%2?3:-1),sign=i%2===0?-1:1,y=19+(9+i%3*3)*sign
       trail.poly([[x,y],[x+2,y+sign],[x+4,y+sign*5],[x+3,y+sign*6],[x,y+sign*4]],mid)
       trail.line(x+1,y+sign,x+2,y+sign*4,hi).px(x+1,y+sign*2,'#ffffff')
     }
   }else if(name==='杜林'){
     let k=trail.box
     if(k[2]>k[0]){
       let x=k[2]-7,y=round((k[1]+k[3])/2)
       under.circle(x,y,12,'#7727ef6a')
       trail.poly([[x-7,y],[x-3,y-7],[x+2,y-6],[x+7,y-1],[x+4,y+5],[x-2,y+6]],'#702b98')
       trail.poly([[x-6,y],[x-3,y-7],[x+2,y-6],[x,y-1]],mid)
       trail.line(x+4,y-4,x+6,y,mid)
       glint(trail,x,y,4,'#ffaf42')
       trail.line(x,y-2,x,y+2,hi).line(x-2,y,x+2,y,'#ffffff')
     }
   }else{
     const a=u+6+n*9
     for(let i=0;i<4;i++)glint(trail,a+4*i,v-5+i%2*6-(i===2?2:0),i%2===0?1:2,i%2===0?hi:mid)
   }
 }
 if(impact&&f<7){
   const [x,y]=impact.map(i=>2*i)
   if(name==='梓兰'){
     path(hit,[[x-12,y+10],[x-6,y+13],[x+4,y+14],[x+14,y+11],[x+15,y+9]],hi)
   }else if(name==='Lancet-2'){
     for(const a of [-125,-45,48,134]){
       const [tx,ty]=ray(hit,x,y,6,a,mid)
       hit.circle(tx,ty,3,mid).line(tx,ty-2,tx+1,ty,hi)
     }
     glint(hit,x,y,3,hi)
   }else{
     glint(hit,x,y,2,hi)
     for(const [a,r] of [[-50,7],[16,5],[131,6]]){
       let start=a*Math.PI/180
       ray(hit,x+Math.cos(start)*(f-2),y+Math.sin(start)*(f-2),r,a,mid)
     }
   }
 }
}
