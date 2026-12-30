'use strict'
// Last pass at the native large-body scale. Add fine marks only on the
// owning plane so the emitter, missile and landing can still be moved apart.
const {palettes,PI,T,polar,arc,star,path,fly}=require('./fx-ink')
module.exports=function accents({name,move,f,tip:[u,v],draw,impact}){
  if(!['attack','skill','hold','ready'].includes(move))return
  const p=palettes[name],{under,flash,trail,hit}=draw
  const x=14,y=16,q=f-3,hold=move==='hold',skill=move==='skill'
  if(move==='ready'||(!hold&&f<3)){
    if(!flash.empty){
      // Keep the hot spot firmly on the detailed equipment tip.
      flash.px(u,v,p.w).px(u+1,v-1,p.b)
      if(f===2||move==='ready')for(const k of [-1,1]){
        flash.line(u+k*4,v-k*4,u+k*6,v-k*6,p.b).px(u+k*3,v-k*3,p.w)
      }
    }
    if(skill&&f){
      for(let i=0;i<3;i++){
        let a=i*T/3-f*.54
        arc(under,x,y+12,13+6*f,5+2*f,a,1.2,p.w+'d9')
      }
    }
    return
  }
  if(move==='attack'){
    if(!flash.empty&&q===0)star(flash,u,v,p,3)
    if(impact&&!hit.empty&&q<2){
      const [a,b]=impact.map(t=>t*2)
      for(const k of [-1,1]){
        const d=q*3+6
        hit.line(a+d,b+k*d,a+d+4,b+k*(d+3),p.b+'c2')
      }
    }
    return
  }
  // Forecast and hold frames have distinct periods. Match the release fade.
  const k=hold?f:q
  const opacity=hold||k<3||['白雪','能天使','伊芙利特','巡林者','砾'].includes(name)?'ff':k===3?'bb':'5b'
  const bright=p.b+opacity,glint=p.w+opacity
  const shine=(l,a,b,ink=glint)=>{
    l.line(a-2,b,a+2,b,bright).line(a,b-3,a,b+3,bright)
    l.line(a,b-1,a,b+1,ink).px(a+1,b,ink)
  }
  switch(name){
    case '白雪':
      if(!hold&&k>=2){
        // 0, 30, 60 degrees. The fourfold rotor repeats at 90 degrees.
        for(let i=0;i<4;i++){
          const a=(k-2)*PI/6+i*PI/2
          arc(trail,104,16,23,23,a+.38,.66,glint)
          trail.line(...polar(104,16,a+.24,10),...polar(104,16,a+.54,8),p.w)
          hit.px(...polar(104,16,a-.12,35),p.w)
        }
      }
      break
    case '砾':{
      const level=hold?4-k:Math.min(4,k+2)
      const r=2*(12+Math.min(3,level))
      for(let i=0;i<level*4;i++){
        const a=-PI*.5+i*T/16+.03
        const r1=r-3
        arc(trail,x,y,r1,r1*.93,a,.22,glint)
        trail.px(...polar(x,y,a+.15,r+2,(r+2)*.93),glint)
      }
      break
    }
    case '伊芙利特':{
      const n=hold?9:[4,7,9,9,9][k]
      for(let i=0;i<n;i++){
        const a=40+i*12,b=23-2*[9,14,10,17,11,13,19][(i*3+k)%7]
        under.line(a+2,b,a+6,b-7,bright).px(a+7,b-10,glint)
        trail.line(a,25,a+3,19,glint)
      }
      break
    }
    case '安洁莉娜':
      if(!hold&&k>=2){
        for(const [a,b] of [[-19,12],[-10,-13],[24,-15],[42,4],[27,28]]){
          arc(hit,a*2,b*2+4,9,3,k,PI,glint)
          hit.line(a*2-7,b*2-3,a*2-7,b*2-4*k,bright)
        }
      }
      break
    case '艾雅法拉':
      if(hold||k<3)for(let i=0;i<9;i++){
        const a=x-16+i*4,b=y-((i*14+k*9)%36)-10
        under.line(a,b,a+1,b-4,bright).px(a,b-5,glint)
      }
      break
    case '能天使':
      if(hold)break
      arc(under,x,y-26,17,4,k,T*.72,p.b)
      flash.line(u+3,v+1,u+13,v-1,p.w)
      // A short muzzle spark follows each pulse without creating a sixth bolt.
      for(const d of [-1,1])flash.line(u+7,v+d*5,u+15,v+d*(k%2?8:6),glint)
      break
    case '拉普兰德':
      if(!hold&&k<3)for(const d of [-1,1]){
        const [a,b]=fly([32,16+6*d],[74,16+24*d],Math.min(1,k*.46+.16),-d*4)
        trail.line(a-3,b-2,a+1,b,'fff298').px(a-1,b-2,p.w)
        path(trail,a,b,[[4,7],[6,10],[7,6]],glint)
      }
      break
    case '因陀罗':
      if(!hold&&k<3)for(let i=0;i<3;i++){
        const a=32+i*8+k*2
        trail.line(a+5,25,a+16,-4,glint)
      }
      break
    case '夜烟':
      if(!hold){
        const a=y-28-k*2
        for(const s of [-1,1]){
          path(under,x,a,[[s*15,-5],[s*21,-6],[s*24,-9]],bright)
          under.line(x+s*8,a-8,x+s*10,a-12,bright)
        }
        under.line(x-4,a-4,x-3,a-6,glint)
      }
      break
    case '远山':
      if(!hold&&k>=2)for(const [a,b] of [[27,1],[49,-9],[47,19],[28,24]]){
        hit.line(a*2+3,b*2-3,a*2+9,b*2-7-k*5,bright)
        shine(hit,a*2+9,b*2-7-k*5)
      }
      break
    case '推进之王':
      if(impact){
        const [a,b]=impact.map(t=>t*2)
        for(let i=0;i<7;i++){
          const angle=i*T/7-.36,dist=[15,26,38,42,45][k]
          path(hit,a,b,[[.33*dist,0],[.58*dist,-4],[.65*dist,0],[dist,0]].map(([r,h])=>polar(0,h,angle,r,r*.5)),bright)
        }
      }
      break
    case '白面鸮':
      if(!hold&&impact&&k<3){
        const [a,b]=impact.map(t=>t*2)
        arc(hit,a,b,16,16,k,T*.47,glint)
        arc(hit,a,b,16,16,k+PI,T*.47,bright)
      }
      break
    case '流星':
      if(k===2)for(const [a,b] of [[40,-12],[49,-3],[53,8],[48,19],[38,27]]){
        hit.line(2*a-3,2*b+12,2*a+4,2*b-11,glint)
      }
      break
    case '黑角':
    case '米格鲁':
      if(!hold){
        const a=name==='黑角'?39:34
        for(const d of [-1,1])shine(trail,a+d*3,y+d*(9+k))
      }
      break
    case '凛冬':
      if(!hold)for(let i=0;i<2;i++){
        let r=18+k*10
        arc(under,x,y-4,r,r*.83,PI*i-.67,1.32,glint)
      }
      break
    case '卡缇':
    case '芙蓉':
      if(!hold)for(const d of [-1,1]){
        const r=21-2*k
        under.line(x+d*r,y-6*k,x+d*r,y-6*k+7,bright)
        shine(under,x+d*r,y-6*k)
      }
      break
    case '玫兰莎':
      if(!hold&&k<2)arc(trail,x,y,38+k*2,38+k*2,-1.36+k*.73,2.38-k*.6,glint)
      break
    case '德克萨斯':
      if(k<4){
        const phase=k%2
        for(let i=0;i<7;i++){
          const a=i*T/7+k*.31
          arc(under,x,y+6,49+6*phase,31+phase*4,a,.51,k<2?glint:'fff5ba')
        }
      }
      break
    default:
      // Branching glints confined to each operator's native palette and tip.
      if(!flash.empty&&k<3)shine(flash,u,v)
  }
}