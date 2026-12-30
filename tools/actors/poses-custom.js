'use strict'
const {Cel}=require('./cel')
const rearView=require('./back-custom')
const {round:R,abs,min,max}=Math
// Keys give the shift of the neck, vertical shift of the whole body (jumps), and leading foot.
// Feet are not part of the breathing keys. Eyelids and loose strands have their own exposures.
const poses={
  idle:   [[0,0],[0,-.5],[0,-1],[0,-.5],[0,.5],[0,0]],
  walk:   [[0,0,0,1],[0,-1],[0,0,0,-1],[0,-1]],
  deploy: [[0,0,-4],[0,0,-1],[0,1],[0,0]],
  launch: [[0,1],[1,-1,-1],[0,0,-3]],
  hurt:   [[-1,0],[-1,1],[0,0]],
  down:   [[-1,0],[-1,1],[-2,2],[-2,3]],
  victory:[[0,0],[0,1],[0,-.5,-1],[0,0,-2],[0,0,0,1],[0,0]],
  ready:  [[0,0],[0,-.5]],
  attack: [[0,0],[-1,1],[-1,0],[1,0,0,1],[1,.5,0,1],[0,0]],
  skill:  [[0,.5],[-1,1],[-1,-.5],[1,-.5,0,1],[1,0,0,1],[0,.5],[0,0],[0,0]],
  hold:   [[0,0],[0,-.5],[1,-.5],[0,0]],
  tired:  [[-1,0],[0,1],[0,.5]]
}
const loose={
  '银灰': /猫耳|翘毛/, '芬':/库兰塔耳/, '雷蛇':/晶蓝角/, '杜林':/小礼帽/,
  '克洛丝':/兔耳/,'梓兰':/帽花|斜檐礼帽/,'阿消':/通讯器|气瓶/
}
const profiles={
  '银灰':    {beat:[0,0,-1,-1,0,0],swing:[0,-1,-1,1,1,0,0,0],smile:'#453348'},
  '雷蛇':    {beat:[0,0,0,0,0,0],swing:[0,0,0,0,-1,0,0,0],smile:'#632d42'},
  '芬':      {beat:[0,1,0,-1,0,0],swing:[0,-1,0,1,0,0,0,0],smile:'#454081'},
  '克洛丝':  {beat:[0,0,1,1,1,0],swing:[0,0,0,-1,1,-1,1,0],smile:'#82394b'},
  '梓兰':    {beat:[0,0,0,1,0,0],swing:[0,1,0,-1,0,1,0,0],smile:'#7b4139'},
  '阿消':    {beat:[0,0,0,0,0,0],swing:[0,0,0,-1,-1,0,0,0],smile:'#7a3039'},
  '杜林':    {beat:[0,0,1,1,0,0],swing:[0,1,0,0,-1,1,0,0],smile:'#453149'},
  'Lancet-2':{beat:[0,0,0,0,0,0],swing:[0,0,0,0,0,0,0,0]}
}
function motion(name,move,f,s,back) {
  let [x,y,air=0,foot=0]=poses[move][f]
  let flourish=0, lean=0, breath=move==='idle', release=move==='skill'||move==='attack'
  let m=profiles[name]
  if(breath){
    flourish=m.beat[f]
    if(name==='梓兰'||name==='杜林'||name==='克洛丝')lean=[0,0,0,1,1,0][f]
    if(name==='雷蛇')x=[0,0,0,-.5,-.5,0][f]
  } else if(release){
    flourish=m.swing[f]
    if(name==='雷蛇'||name==='阿消'||name==='克洛丝'){
      x=(move==='skill'?[0,-.5,0,1,-1,.5,-.5,0]:[0,0,.5,1,-1,0])[f]
      if(name==='阿消'&&move==='skill'&&f===5)x=-1
    }
    if(name==='芬'&&move==='skill'){x=[0,-1,0,0,0,0,0,0][f];y=[0,1,0,-1,-1,-.5,0,0][f]}
    if(name==='梓兰'||name==='杜林')x*=.65
  } else if(move==='victory'){
    flourish=[0,1,0,-1,1,0][f]
    if(name==='银灰'||name==='梓兰'||name==='阿消'){
      air=0;y=[0,.5,-1,-1,.5,0][f];lean=f===4?-1:0
    }
  } else if(move==='walk')flourish=[0,0,1,0][f]
  if(name==='Lancet-2'){
    air=move==='deploy'||move==='launch'?air:0;foot=0;lean=0
    if(move==='victory')y=[0,1,0,1,0,0][f]
    else if(move==='down')y=[0,1,1,2][f]
    else if(move==='skill')y=[0,1,1,0,0,0,0,0][f]
    else if(move==='hurt')y=f===0?1:0
    else y=0
    x=0
  }
  const snap=v=>Math.sign(v)*R(abs(v)*s)
  const offset=back?(name==='芬'||name==='Lancet-2'?-1:-2):0
  return {dx:snap(x),dy:snap(y+air)+offset,bend:snap(y),lift:snap(air)+offset,foot,lean,flourish}
}
function face(name,move,f,s,x,y,expression) {
  if(name==='Lancet-2')return
  const win=move==='victory'&&[2,3].includes(f)
  const closed=(move==='idle'&&f===4)||move==='hurt'&&f<2||move==='down'&&f>1||move==='tired'&&f===1
  const shade=profiles[name].smile
  if(win&&name==='克洛丝'){
    if(s===2) expression.rect(x+14,y+16,3,2,'#983e50').px(x+15,y+17,'#ff7b88')
    else expression.px(x+7,y+8,shade)
  }
  if((!closed&&!win)||name==='克洛丝')return
  let centers=s===1?[5,9]:[11,19]
  if(name==='梓兰')centers=centers.slice(0,1)
  for(const cx of centers){
    const u=x+cx,v=y+(s===2?14:7)
    if(s===1){
      expression.px(u,v-1,'#ffe4d6').px(u,v,shade)
      if(name==='银灰')expression.px(u+(cx===5?-1:1),v-1,'#f8d7c9')
    }else{
      expression.rect(u-1,v-2,3,4,'#ffeadc')
      if(['杜林','芬','银灰','阿消'].includes(name))expression.px(u+(cx===11?-2:2),v-2,'#ffdfcc')
      if(win)expression.line(u-1,v,u,v-1,shade).px(u+1,v,shade)
      else expression.line(u-1,v,u+1,v,shade).px(u+(cx===11?-2:2),v-1,shade)
    }
  }
}
// Build animation from the original named Aseprite cels. The source and its hidden shadow
// are never raster-scaled or painted over in place.
function model(source,name,back) {
  if(back){
    const body=new Cel();rearView({name,body})
    return {w:15,h:16,parts:[{name:'背身 · 发与衣',src:body}]}
  }
  return {w:source.w,h:source.h,parts:source.layers.flatMap((layer,i)=>layer.visible?[{name:layer.name,src:source.frames[0].cels[i]}]:[])}
}
function drawBody(model,{name,move,f,back,s,dx,dy,bend,lift,foot,lean,flourish},output,expression,glint) {
  let idle=move==='idle', release=move==='attack'||move==='skill', style=loose[name]
  const cx=s===1?7:15, neck=s===1?9:19, sole=back?15:s===1?13:28
  const faceTop=s===1?6:12
  model.parts.forEach(({name:label,src},i)=>{
    if(!src)return
    const dst=output[i]
    src.each((x,y,c)=>{
      let ax=0,ay=0, t=(x<cx?-1:1)
      const tail=back?((name==='芬'&&((x<4&&y>=9)||(x>=11&&y>11)))||(name==='阿消'&&x<4&&y>4)||(name==='克洛丝'&&(x<4||x>10)&&y>=9)):/尾|双马尾/.test(label)
      const boot=(y>=sole-1*s&&abs(x-cx)<=s*3.3&&!tail)||/鞋|靴$|轮胎/.test(label)
      if(boot) {
        if(foot&&t===foot){ax=t*s;ay=move==='walk'?-s:0}
        if(move==='walk'&&t!==foot&&foot!==0)ax=-t*s
      } else if (y<=neck || tail || /发|帽|角|耳|配饰|翘毛|脸|眉|眼|盔|气瓶|金属|天线/.test(label)) {
        ax=dx;ay=bend
        if(lean&&y<=faceTop-s)ax+=lean
        if(lean&&x>cx&&y<=faceTop)ay+=lean
        if(tail&&y>=neck){
          const drift=(idle?[0,0,1,1,0,0][f]:release?[0,0,1,-1,-1,0,0,0][f]:foot)
          ax+=drift*t
          if(y>=sole-2*s)ay-=drift
        }
        if(style&&flourish){
          const tip=back?(y<4&&name!=='阿消'):(style.test(label)||label==='轮廓'&&y<s*3)
          if(tip&&y<5*s){
            if(name==='克洛丝'){
              const lag=idle&&t>0?[0,0,0,1,1,0][f]:flourish
              ay+=lag*s;ax+=lag*t
            }else if(name==='杜林'||name==='梓兰'){
              ay+=t>0?flourish:0
            }else if(name==='芬'||name==='银灰'){
              if(y<3*s)ax+=flourish*t
            }
          }
        }
      } else {
        const tBody=max(0,(sole-y)/(sole-neck))
        ax=R(dx*tBody);ay=R(bend*tBody)
        if(move==='down'&&f>=2&&y>=sole-2*s)ax+=t*s
      }
      if(name==='Lancet-2'&&y>=11*s){ax=0;ay=0}
      if(name==='Lancet-2'&&move==='walk'&&y>=11*s&&(x<4*s||x>10*s)&&((x+y+f)%4===1))c='#6b6f78'
      if(name==='雷蛇'&&idle&&f>=2&&f<=4&&(/晶蓝角/.test(label)||back&&y<3)&&((x+f)%3===0))c='#90f8ff'
      if(name==='银灰'&&label==='金耳饰'&&idle&&f===3)c='#fff09a'
      if(move==='hurt'&&f===0&&((x-y)%3===0)&&(c>>>24)>50)c='#ffa492'
      const xx=x+ax,yy=y+ay+lift
      // The neck and the gait have a one-pixel overlap line on the jacket.
      if(bend<0&&y>=neck-1&&y<sole-1&&y<neck+4*s&&!tail&&abs(x-cx)<s*3.4)dst.px(xx,yy+1,c)
      if(foot&&boot&&y===sole-1&&abs(x-cx)<s*3)dst.px(x,yy,c)
      dst.px(xx,yy,c)
    })
  })
  if(!back)face(name,move,f,s,dx,dy,expression)
  if(name==='Lancet-2'&&move==='idle'&&f>0&&f<5){
    if(!back){
      let t=[0,0,1,1,0,0][f]
      let x=s===2?15:7,y=(s===2?14:7)+dy
      glint.rect(x-s,y-s,s*2+1,2*s,'#293142').rect(x+t*s,y-s,s,s*2-1,'#ff3943').px(x+t*s,y-s,'#ffe2b8')
    } else {
      glint.px(14,6+dy,f===3?'#ffd575':'#cc6056').px(10,10+dy,f===2?'#afffe3':'#43ab94')
    }
  }
  if(move==='victory'&&(f===2||f===3||f===4)){
    for(const [u,v] of [[0,4],[15,2]]){
      const x=u*s+(u===0?-f:f-1),y=(v+3-f)*s
      glint.line(x-1,y,x+1,y,'#ffc859').line(x,y-1,x,y+1,'#ffe7a3').px(x,y,'#ffffdc')
      if(s===2&&f===3)glint.line(x,y-3,x,y+3,'#ffea95').px(x,y,'#ffffeb')
    }
  }
}
module.exports={motion,model,drawBody,poses}
