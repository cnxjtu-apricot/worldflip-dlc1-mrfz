'use strict'
const {Cel}=require('./cel')
const rearView=require('./back')
const {round:R,abs,min,max,sign}=Math

// All offsets use source coordinates. Each key controls the shoulders (x,y),
// jump above the ground, then the side of the foot taking the weight.
const poses={
 idle:[[0,0],[0,-.38],[0,-.8],[0,-.4],[0,.2],[0,0]],
 walk:[[0,0,0,1],[.5,-.65],[0,0,0,-1],[-.5,-.65]],
 deploy:[[0,0,-4],[0,0,-1],[0,1],[0,0]],
 launch:[[0,1],[1,-.5,-1],[0,0,-3]],
 hurt:[[-1,0],[-1,1],[0,0]],
 down:[[-1,0],[-1,1],[-2,2],[-2,3]],
 victory:[[0,0],[0,1],[0,0,-1],[0,0,-2],[0,.5,0,1],[0,0]],
 ready:[[0,0],[.5,-.5]],
 attack:[[0,0],[-1,.5],[-1,-.5],[1,0,0,1],[1,.5,0,1],[0,0]],
 skill:[[0,.5],[-1,1],[-1,-.5],[1,-.5,0,1],[1,0,0,1],[0,.5],[0,0],[0,0]],
 hold:[[0,0],[0,-.5],[1,-.5],[0,0]],
 tired:[[-1,0],[0,1],[0,.5]]
}
// Attack keyframes and individual eight-cel releases. The fourth pose meets
// the contact / projectile event, with room for the recoil on the next cel.
const attack={
 ram:[[0,0],[0,.5],[-.5,1],[1,0],[0,.5],[0,0]],
 cut:[[0,0],[-.5,.6],[-1,0],[1.5,0,0,1],[1,1,0,1],[0,0]],
 brace:[[0,0],[-.5,0],[0,1],[1,1,0,1],[1,.4],[0,0]],
 draw:[[0,0],[.6,-.6],[-1,0],[1,0,0,1],[-.4,.5],[0,0]],
 cast:[[0,0],[-.5,.5],[0,-.7],[.8,-.4],[.5,.5],[0,0]],
 mend:[[0,0],[-.5,.5],[0,-.4],[.5,-1],[0,-.5],[0,0]],
 fire:[[0,0],[0,.5],[.6,0],[1,-.5],[-1,-.5],[0,0]],
 lunge:[[0,0],[-1,.5],[-1,1],[2,.5,0,1],[1,1,0,1],[0,0]],
 throw:[[0,0],[-1,0],[-1,-1],[1,-.5,0,1],[1,1,0,1],[0,0]]
}
// [normal, win, blink ink, accent, idle sway, loose detail, release].
const style={
 'Castle-3':['ram','signal','50373b','ffb948',0,'tread',[[0,0],[0,1],[-1,1],[1,-1],[.5,0],[0,.5],[0,0],[0,0]]],
 '夜刀':['cut','salute','303449','69dbea',-1,'tie',[[0,0],[-1,1],[-.5,-1],[1,-1,0,1],[1,.5,0,1],[1,0],[.5,0],[0,0]]],
 '黑角':['brace','salute','192e46','45eaff',.5,'horn',[[0,0],[-1,0],[0,1],[1,1,0,1],[1,.5,0,1],[0,1],[0,1],[0,0]]],
 '巡林者':['draw','nod','a24d41','7dcfff',1,'scale',[[0,0],[1,0],[-1,.5],[1,-.5],[0,1],[1,0],[-1,-.5],[0,0]]],
 '12F':['cast','nod','814038','8effcb',-.5,'fin',[[0,.5],[0,1],[-1,0],[0,-1],[1,-.5],[0,-.5],[0,.5],[0,0]]],
 '香草':['lunge','bounce','932550','ffdf6e',-1,'horn',[[0,0],[-1,.5],[0,-.5],[1,-1,0,1],[0,-1],[0,-.5],[.5,0],[0,0]]],
 '翎羽':['lunge','salute','643318','ffb241',.5,'crest',[[0,0],[-1,1],[.5,-1],[1,-1,-1,1],[2,0,0,1],[1,.5],[0,.5],[0,0]]],
 '玫兰莎':['cut','nod','852054','f788bc',-.5,'ears',[[0,.5],[0,1],[-1,-1],[1,-1],[1,0,0,1],[.5,.5],[.5,0],[0,0]]],
 '卡缇':['brace','bounce','662474','7fc8ff',1,'ribbon',[[0,0],[0,.5],[-.5,1],[0,-1],[0,-1,-.5],[.5,0],[0,.5],[0,0]]],
 '米格鲁':['brace','nod','83314c','ffb259',-.5,'flop',[[0,.5],[0,1],[-1,.5],[1,1,0,1],[1,1],[.5,.5],[0,.5],[0,0]]],
 '安德切尔':['draw','salute','974926','ffe275',1,'halo',[[0,0],[-.5,0],[-1,-.5],[1,-1,0,1],[-1,0],[.5,.5],[0,0],[0,0]]],
 '炎熔':['cast','jump','3c1c73','f07bea',-.5,'twin',[[0,0],[-1,1],[0,-1],[1,-.5,-1],[1,-.5],[0,.5],[.5,.5],[0,0]]],
 '芙蓉':['mend','bounce','532a87','84f6c7',1,'buns',[[0,.5],[0,1],[0,-.5],[.5,-1,-.5],[0,-1],[0,-.5],[-.5,.5],[0,0]]],
 '夜烟':['cast','jump','942c33','ff3856',.5,'hat',[[0,0],[0,1],[-1,1],[1,-1],[1,-.5],[-.5,.5],[0,.5],[0,0]]],
 '远山':['cast','bow','642536','ff9c8b',-1,'gem',[[0,0],[-.5,.5],[0,-.5,-1],[0,0,-2],[.5,0,-2],[0,-.5,-1],[0,0,-1],[0,0,-.5]]],
 '杰西卡':['fire','nod','354328','b5f8e3',1,'muffs',[[0,.5],[-.5,1],[-1,.5],[1,.5],[-1,.5],[0,1],[-.5,.5],[0,0]]],
 '流星':['draw','bow','124441','78e9ba',-.5,'mane',[[0,0],[-.5,.5],[-1,-1],[1.5,-1,0,1],[-1,-.5],[.5,.5],[0,.5],[0,0]]],
 '白雪':['throw','salute','574c83','abdaff',1,'ears',[[0,.5],[-1,1],[-1,-.5,-1],[1,-.5,-1,1],[1,1,0,1],[-.5,.5],[0,0],[0,0]]],
 '砾':['cut','wink','743f2a','ffbaa1',-.5,'band',[[0,0],[-1,0],[0,1],[1,0,0,1],[1,.5,0,1],[.5,1],[0,.5],[0,0]]],
 '白面鸮':['mend','nod','76461e','8ffff4',.5,'feather',[[0,0],[0,1],[0,-.5],[0,-.5,-1],[0,0,-1],[.5,0,-1],[0,-.5],[0,0]]],
 '凛冬':['cut','salute','3f536d','ff6b78',-1,'streak',[[0,.5],[-1,1],[-.5,-.5],[0,-1],[.5,-1],[1,-.5,0,1],[0,.5],[0,0]]],
 '德克萨斯':['cut','bow','6f462e','fbd074',.5,'ears',[[0,.5],[0,1],[0,-.5],[0,-1],[0,-1],[1,.5,0,1],[0,.5],[0,0]]],
 '芙兰卡':['lunge','wink','6d4626','ffcd58',-1,'fox',[[0,.5],[-.5,0],[-1,-.5],[2,0,0,1],[1,.5,0,1],[.5,.5],[-.5,0],[0,0]]],
 '因陀罗':['lunge','jump','705222','ffe587',1,'stripes',[[0,.5],[-1,1],[1,0],[2,.5,0,1],[-.5,1],[1,.5,0,1],[0,.5],[0,0]]],
 '拉普兰德':['cut','wink','4b4351','c4d7ff',-1,'wolf',[[0,.5],[-1,1],[.5,-1],[1,-.5,0,1],[-1,0],[1,.5,0,1],[-.5,0],[0,0]]],
 '能天使':['fire','bounce','703137','ffdc6a',1,'halo',[[0,0],[0,.5],[1,-.5],[1,-1],[-1,-1],[.5,-1],[-.5,-.5],[0,0]]],
 '推进之王':['cut','nod','71432d','ffcf57',-.5,'lion',[[0,0],[-1,1],[.5,0,-3],[1,1,0,1],[1,1,0,1],[0,.5],[0,-.5],[0,0]]],
 '伊芙利特':['fire','jump','85202e','ff753a',1,'horn',[[0,0],[0,1],[.5,1],[1,.5,0,1],[-1,1],[.5,.5,0,1],[-.5,.5],[0,0]]],
 '艾雅法拉':['cast','bow','884261','ffaaa0',-.5,'curl',[[0,.5],[0,1],[-.5,-.5],[0,-1,-1],[.5,-1],[0,-.5],[-.5,.5],[0,0]]],
 '安洁莉娜':['cast','bounce','81213b','78edff',1,'twin',[[0,0],[0,.5],[0,-.5,-1],[1,0,-2],[0,0,-3],[0,0,-2],[-.5,0,-1],[0,0,-1]]]
}
require('./storyboards').attachBodies(style)
const celebrations={
 bow:[[0,0],[0,.5],[0,1],[1,1],[.5,.5],[0,0]],
 salute:[[0,0],[0,.5],[0,-.5],[0,-1],[.5,.5],[0,0]],
 nod:[[0,0],[.5,.5],[1,1],[0,-.5],[0,.5],[0,0]],
 wink:[[0,0],[-1,.5],[.5,0],[1,-.5],[1,0],[0,0]],
 jump:poses.victory,
 bounce:[[0,0],[0,1],[.5,-.5,-1],[0,0,-3],[.5,1],[0,0]],
 signal:[[0,0],[0,1],[-.5,.5],[.5,-1],[0,.5],[0,0]]
}
function motion(name,move,f,s,back){
 const [action,win,,,sway,feature,release]=style[name]
 let keys=move==='attack'?attack[action]:move==='skill'?release:move==='victory'?celebrations[win]:poses[move]
 let [x,y,air=0,foot=0]=keys[f],flourish=0,lean=0
 if(move==='idle'){
   x=sway*[0,.3,.15,.5,.5,0][f]
   flourish=[0,0,1,1,-1,0][f]*sign(sway)
   // Let the crest follow the head with one cel of delay.
   if(f===3)lean=sign(sway)
   if(['brace','ram'].includes(action))y=[0,-.2,-.5,-.35,.4,0][f]
 }
 if(move==='skill'||move==='attack')flourish=[0,-1,-1,1,1,-1,0,0][f]
 if(move==='hold'){
   if(['白面鸮','安洁莉娜','远山'].includes(name)){
     x=[0,.5,0,-.5][f];y=0;air=[-1,-1.5,-2,-1.5][f]
     if(name==='白面鸮')air*=.5
   }else if(action==='brace'){x=[.5,.5,1,1][f];y=[.5,0,.5,1][f]}
   else if(action==='fire'){x=[1,.5,-.5,0][f];y=[0,-.5,-.5,0][f]}
   flourish=[0,1,0,-1][f]
 }
 if(move==='walk')flourish=[1,0,-1,0][f]
 if(move==='victory'){
   flourish=[0,-1,0,1,1,0][f]
   if(win==='wink'||win==='bow')lean=f===3?1:0
 }
 if(feature==='tread'){
   if(move==='walk'){x=0;y=[0,-.5,0,.5][f]}
   if(move==='down'){x=0;y=[0,1,1,2][f]}
   if(move==='idle')y=[0,0,-.5,-.5,0,0][f]
   foot=0
 }
 const snap=v=>sign(v)*R(abs(v)*s)
 return {dx:snap(x),dy:snap(y+air),bend:snap(y),lift:snap(air),foot,lean,flourish}
}

function model(source,name,back){
 const {w,h}=source
 const read=(name,src)=>({name,src})
 let parts
 if(back){
   const body=new Cel()
   rearView({name,source,body})
   parts=[read('背身 · 发与衣',body)]
 }else{
   parts=source.layers.flatMap((layer,i)=>layer.visible?[read(layer.name,source.frames[0].cels[i])]:[])
 }
 const composite=new Cel(0,0,w,h)
 parts.forEach(p=>{if(p.src)composite.paste(p.src)})
 return {w,h,parts,composite}
}

// Blink only over exposed eyes: masks, glasses, locks and non-human heads
// keep their own outlines. Coordinate windows are measured on the source.
function expression(face,model,p,win){
 const {name,move,f,s,dx,dy}=p
 const [kind,gesture,ink]=style[name]
 const closed=(move==='idle'&&f===4)||(move==='hurt'&&f<2)||(move==='down'&&f>=2)||(move==='tired'&&f===1)
 const blink=win||closed||(move==='skill'&&f===1&&['mend','cast'].includes(kind))
 if(!blink||kind==='ram'||name==='夜刀'||name==='黑角')return
 if(name==='巡林者'){
   if(s===1)face.px(dx+3,dy+6,'#f8e6dc').px(dx+6,dy+6,'#f8e6dc')
   else {
     face.line(dx+4,dy+12,dx+6,dy+11,'#f8e6dc',2)
     face.line(dx+14,dy+12,dx+17,dy+11,'#f8e6dc',2)
     face.line(dx+13,dy+13,dx+17,dy+12,'#813c40')
   }
   return
 }
 if(name==='12F'){
   if(s===1)for(const x of [5,9])face.px(dx+x,dy+7,'#fff2d1')
   if(s===2){
     for(const x of [10,19])face.rect(dx+x,dy+11,2,3,'#fff2d1').line(dx+x-1,dy+13,dx+x+1,dy+13,'#814038')
   }
   return
 }
 const color='#'+ink
 const skin=({砾:'#ffca99',因陀罗:'#fbdac3',翎羽:'#ffe2c2'})[name]||(s===1?'#fff7e9':'#fff6e7')
 const happy=win&&!['nod','bow','salute'].includes(gesture)
 for(const side of [-1,1]){
   if(name==='白雪'&&side<0||name==='能天使'&&side>0)continue
   if(win&&gesture==='wink'&&side>0)continue
   const gx=(s===1?7:15)+side*2*s,gy=7*s,u=dx+gx,v=dy+gy
   if(s===1){
     face.px(u,v-1,skin).px(u,v,color)
   }else{
     for(let x=gx-2;x<=gx+2;x++)for(let y=12;y<=15;y++){
       // Respect bangs occluding either corner.
       const c=model.composite.get(x,y)
       if(c===0||c===255)continue
       if(model.parts.some(({name:layer,src})=>/眼睛|眼眸|眼光|眉峰|眉|眼神|冰蓝眼/.test(layer)&&src&&src.get(x,y)===c))
         face.px(x+dx,y+dy,skin)
     }
     if(happy)face.line(u-1,v,u,v-1,color).px(u+1,v,color)
     else face.line(u-1,v,u+1,v,color)
   }
 }
 if(happy&&!['白雪','砾'].includes(name)){
   if(s===1)face.px(dx+7,dy+8,'#9b384b')
   else face.rect(dx+14,dy+17,3,2,'#a93453').px(dx+15,dy+18,'#ff9d84')
 }
}
// Coordinates measured separately on the 15/31-pixel fronts. The lamp
// rides its panel, including the partial lift on the lower edge of a cab.
const lamps={
 'THRM-EX':          [[6,4,3],[14,8,6],'#ffe78f'],
 '正义骑士号':        [[11,10,1],[20,18,2],'#62ecff'],
 'Friston-3':       [[6,5,2],[12,10,4],'#ffabb0'],
 'PhonoR-0':        [[10,6,1],[20,11,2],'#ff7035'],
 'CONFESS-47':       [[9,4,2],[19,7,2],'#fdecb4'],
 '天空盒':            [[7,7,1],[14,14,2],'#5ecfff'],
 'GALLUS²':          [[5,8,1],[10,17,2],'#ffb447'],
 'Mechanist(卫戍协议)':[[5,6,5],[10,13,10],'#ffec85'],
 '“暴躁铁皮”':        [[6,6,3],[13,12,5],'#ff4c19']
}
function panelLight(out,p){
 const {name,f,s,dx,bend}=p
 if(name==='Miss.Christine'){
   if(f===4){
     for(const x of (s===1?[4,9]:[8,19])){
       if(s===2)out.rect(x-1,13,5,3,'#16392c').rect(x,15,3,1,'#54cbcf')
       else out.rect(x,6,2,1,'#225949')
     }
   }else if(f===1){
     for(const x of (s===1?[5,9]:[10,20]))out.px(x,s===1?6:14,'#e2ffff')
   }
   return
 }
 const lamp=lamps[name]
 if(!lamp||f<1||f>4)return
 const [base,row,width]=lamp[s-1]
 const t=max(0,min(1,(10*s-row)/(5*s)))
 const x=base+R(dx*t)+R([0,0,.38,.75,1,0][f]*(width-1)),y=row+R(bend*t)
 out.px(x,y,f===2||f===3?'#fffdee':lamp[2])
 if(s===2&&f<4)out.px(x,y+1,lamp[2])
}
function signals(out,p,win){
 if(!p.back&&p.move==='idle')panelLight(out,p)
 const {name,move,f,back,s,dx,dy}=p
 const [,,,shine]=style[name],glow='#'+shine
 const stamp=(x,y,c)=>out.px(dx+x,dy+y,c)
 if(name==='Castle-3'&&move!=='down'&&!(move==='idle'&&f===0)){
   const active=[1,3,4].includes(f)
   if(back){
     stamp(3,9,active?glow:'#90272c')
     stamp(11,9,active?glow:'#90272c')
   }else if(s===1){
     stamp(9,3,active?'#ffebb3':'#b24139')
     if(active)stamp(10,3,'#ff6551')
   }else{
     out.rect(dx+20,dy+4,2,2,active?'#fc663e':'#ba4138')
     if(active)stamp(20,4,'#fff5a4')
   }
 }
 if((move==='idle'&&f>0&&f<5)||(move==='skill'&&f>1&&f<6)||(move==='hold'&&f%2===0)){
   if(!back&&name==='夜刀'){
     const x=[5,5,6,8,9,10][f]
     stamp(x*s,(s===1?6:13),'#bbb5c8')
   }
   if(!back&&name==='黑角'&&f%2===0){
     for(const x of s===1?[3,11]:[6,23])stamp(x,s===1?7:14,glow)
   }
   if(!back&&name==='夜烟'&&move!=='idle'){
     for(const x of s===1?[5,9]:[11,19])out.rect(x+dx,dy+7*s,s,1,glow)
   }
   if(!back&&name==='米格鲁'&&move==='idle'&&f===2)stamp(s===1?4:8,6*s,'#fff8bb')
   if(!back&&name==='卡缇'&&move==='idle'&&f===3)stamp(s===1?10:20,3*s,'#ffffff')
 }
 if(win||move==='victory'&&f===4){
   const a=s===1?7:15
   for(const t of [-1,1]){
     const x=a+t*((8+f)*s),y=(t<0?8-f:5-f)*s
     out.line(x-s,y,x+s,y,glow).line(x,y-s,x,y+s,glow).px(x,y,'#ffffff')
     if(s===2&&f===3)out.px(x,y-3,'#fffab2').px(x,y+3,'#fffab2')
   }
 }
}
function drawBody(model,p,output,face,glint){
 const {name,move,f,back,s,dx,bend,lift,foot,lean,flourish}=p
 const [,,,,sway,feature]=style[name]
 const machine=feature==='tread', idle=move==='idle'
 const cx=s===1?7:15,neck=s===1?9:19,sole=s===1?13:28
 const win=move==='victory'&&(f===2||f===3)
 const swing=move==='skill'||move==='attack'
 const drift=idle?[0,0,1,1,0,0][f]:swing?[0,0,1,-1,-1,0,1,0][f]:move==='walk'?foot:flourish
 model.parts.forEach(({name:layer,src},i)=>{
   if(!src)return
   const dst=output[i],line=new Map()
   const locks=/尾|披风|长发|披肩|后发|飘带|羽翼|鬓/.test(layer)
   const crown=/发|帽|耳|角|头带|翎|翼|棘|面罩|头盔|眼|瞳|长吻|面甲|颌鳞|颈鬣|眉棱|触角/.test(layer)
   const feet=/鞋|靴$|轮胎/.test(layer)
   const ornament=/帽羽|斜光环|光环|盘角|尖角|团髻|翘毛|猫耳|发带/.test(layer)
   src.each((x,y,c)=>{
     const side=x<cx?-1:1,r=abs(x-cx)
     const tail=(locks||back||layer==='轮廓')&&r>=3.4*s&&y>=neck-2*s
     const boot=(!tail&&y>=sole-s&&r<=3.2*s)||feet&&y>neck+1*s
     let ax=0,ay=0
     if(machine){
       const weight=max(0,min(1,(10*s-y)/(5*s)))
       ax=R(dx*weight);ay=R(bend*weight)
       if(y>=11*s&&move==='walk'&&r>=s*3&&((x+y+f)%4===0)&&(c>>>24)>15)c='#aaa08d'
     }else if(boot){
       if(foot&&side===foot){ax=side*s;ay=move==='walk'?-s:0}
       if(foot&&move==='walk'&&side!==foot)ax=-side*s
       if(move==='down'&&f>1)ax=side*s
     }else if(y<=neck||tail||crown||ornament){
       ax=dx;ay=bend
       if(y<4*s&&lean)ax+=lean
       // Secondary cels are hinged at the collar or crest. Hair, lashes,
       // ears and ribbons settle on different beats than the shoulders.
       if(tail&&move==='down')ay=R(ay*min(1,max(.2,(sole-y)/(sole-neck))))
       if(tail&&drift&&y>=neck){
         const length=min(1,(y-neck+1)/(3*s))
         ax+=R(length*s*drift*(swing?1:side))
         if(y>=sole-s)ay-=drift
       }
       if(flourish&&y<5*s){
         const tips=y<=2*s
         if(['ears','fox','wolf','twin','horn','lion','feather','band','buns'].includes(feature)&&tips&&r>2*s){
            if(side===sign(sway)||swing)ax+=flourish*side
         }else if(feature==='halo'&&(ornament||y<s*2||name==='安德切尔'&&r>=4*s)){
            ay+=flourish
         }else if(['crest','hat','mane'].includes(feature)&&tips&&side===(back?-1:1)){
            ay+=flourish
         }else if(['ribbon','flop','gem','curl','muffs','fin'].includes(feature)&&r>=5*s){
            ay+=flourish
         }else if(feature==='scale'&&tips)ax+=flourish
       }
     }else{
       const mix=max(0,(sole-y)/(sole-neck))
       ax=R(dx*mix);ay=R(bend*mix)
     }
     if(move==='hurt'&&f===0&&((x+y)%3===0)&&(c>>>24)>50)c='#ffac96'
     const xx=x+ax, yy=y+ay+lift
     // When the torso lengthens, bridge the horizontal seam under the chin.
     if(bend<0&&y>=neck&&y<sole-1&&!tail&&r<3.6*s)dst.px(xx,yy+1,c)
     if(foot&&boot&&y===sole-s&&r<3.3*s)dst.px(x,yy,c)
     // Keep treads, hems and strands intact where separate parts move
     // by a whole pixel relative to one another on this cel.
     for(const k of [x+y*64-1,x+(y-1)*64,x+(y-1)*64-1,x+(y-1)*64+1]){
       const q=line.get(k)
       if(!q||boot&&q.boot&&side!==q.side)continue
       const steps=max(abs(xx-q.x),abs(yy-q.y))
       for(let j=1;j<steps;j++){
         let a=R(xx+(q.x-xx)*j/steps),b=R(yy+(q.y-yy)*j/steps)
         if(!dst.get(a,b))dst.px(a,b,j*2<steps?c:q.c)
       }
     }
     line.set(x+y*64,{x:xx,y:yy,c,side,boot})
     dst.px(xx,yy,c)
   })
 })
 if(!back)expression(face,model,p,win)
 signals(glint,p,win)
}
module.exports={motion,model,drawBody,poses}
