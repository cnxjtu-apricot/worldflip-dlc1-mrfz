'use strict'
// Per-operator boards. Each selection binds a two-hand rig, a key pose,
// a particle family and a colour ramp to the corresponding source sprite.
const fs=require('node:fs'),path=require('node:path')
const choices={}
const owners=new Map(require('../../content/角色设计/干员角色卡设计.json').cards.map(c=>[c.id,c]))
const {branches}=require('./行动参数')
const rigs={
 芙蓉:'injector serpent flower sun',艾雅法拉:'frost volcano',安洁莉娜:'brush orbit cage bell horn mic wave relic wind scepter fan flute umbrella',远山:'book crystal tablet scroll drum violin harp lyre radio',白面鸮:'drone vial owl staff lantern',炎熔:'emberknife knife',
 玫兰莎:'great saw violet whip katana cleaver saber scissors club',芙兰卡:'wire cane',夜刀:'mist short',香草:'rally flag',翎羽:'spear plume glaive fork',凛冬:'winter axe scythe',推进之王:'lion hammer wrench mace',
 杰西卡:'pistol cat',安德切尔:'archer launcher rifle harpoon',能天使:'angel cannon minigun rail bowgun',伊芙利特:'burn jet',流星:'forest bow',巡林者:'ranger',
 黑角:'noir shield',卡缇:'cardi shell pan',米格鲁:'beagle sawshield barricade',砾:'twin kukri',拉普兰德:'fang',德克萨斯:'amber dual',因陀罗:'tiger claws fists tail',白雪:'star hook bomb trap dart disc', 'Castle-3':'castle bot'
}
const byWeapon=new Map(Object.entries(rigs).flatMap(([base,line])=>line.split(' ').filter(Boolean).map(w=>[w,base])))
const pigments=(rgb,fn)=>rgb.match(/../g).map((hex,i)=>Math.max(0,Math.min(255,Math.round(fn(parseInt(hex,16),i)))).toString(16).padStart(2,'0')).join('')
for(let line of fs.readFileSync(path.join(__dirname,'../../content/角色设计/动作分镜.tsv'),'utf8').trimEnd().split(/\r?\n/).slice(1)){
  let [id,name,weapon,style,color,mark,victory,override]=line.split('\t')
  let base=override||byWeapon.get(weapon)
  if(!base||choices[name])throw Error('检查动作分镜 '+line)
  const palette={d:pigments(color,(a,i)=>a*.32+[9,6,28][i]),m:pigments(color,(a,i)=>a*.74+[7,2,12][i]),b:color,w:pigments(color,a=>a*.19+206)}
  const {branch}=owners.get(id),[module]=branches[branch]
  choices[name]={id,name,weapon,base,style,palette,mark,victory,branch,module}
}
function profile(n){return choices[n]}
function attachBodies(style){
 for(let {base,name,palette:p,victory,style:cue} of Object.values(choices)){
   let [move,,ink,,sway,feature,pattern]=style[base]
   const surge=['crush','meteor','wolf'].includes(cue), elevated=['bloom','vortex','summon','song'].includes(cue)
   let poses=pattern.map((k,i)=>{
     let [x,y,air=0,foot=0]=k
     if(i===3&&surge){y+=.5;foot=1}
     if(elevated)air=Math.min(air,[0,0,-1,-2,-2,-1,0,0][i])
     return [x,y,air,foot]
   })
   style[name]=[move,victory,ink,p.b,sway,feature,poses]
 }
}
function attachHands(rows){
 for(let {base,name,palette:p,weapon,victory} of Object.values(choices)){
   const source=rows[base]
   const row=rows[name]={...source,clips:{...source.clips},accent:'#'+p.b}
   row.main=weapon
   if(source.main===source.off)row.off=weapon
   if(weapon==='tail')row.off=null
   if(weapon==='book')row.off='cards'
   if(weapon==='pan')row.off='short'
   if(source.style!=='bot'&&source.style!=='guard'){
     let gesture={bow:'heart bow bow',nod:'listen heart bow',salute:'raise salute salute',wink:'wave greet heart',jump:'raise cheer cheer',bounce:'wave cheer greet',signal:'both raise both'}[victory]
     row.clips.victory=[source.clips.victory[0],...gesture.split(' '),...source.clips.victory.slice(-2)]
   }
 }
}
function attachInk(palettes){
 for(let {name,palette} of Object.values(choices))palettes[name]=palette
}
// Reconstruct the rear fringe from the layered source. Retain the outer
// locks, headwear and shoulder silhouette. Eyes and face never show through.
function back({name,source,body}){
 const {Cel}=require('./cel')
 const flat=new Cel(),locks=new Map(),coats=new Map(),machine=choices[name].base==='Castle-3'
 const part=source.layers.map(l=>l.name).join(' ')
 const braid=/辫|束发|马尾|扎发|发簪|发绳|发结/.test(part), hood=/兜|面罩|连帽|头盔|宽檐/.test(part)
 let length=0,tip=7
 const put=(map,c)=>map.set(c,(map.get(c)||0)+1)
 source.layers.forEach((l,i)=>{
    const c=source.frames[0].cels[i]
    if(!l.visible||l.name==='投影'||!c)return
    flat.paste(c)
    c.each((x,y,rgba)=>{
      if((rgba&255)<100||rgba===255)return
      if(/后发|发梢|发尾|长发|披发|马尾|鬓|后脑/.test(l.name)&&y>8){length++;tip=Math.max(tip,y)}
      if(/发|冠|毛|机身|帽|发髻|头盔|兜|刘海|鬓/.test(l.name)&&y<8)put(locks,rgba)
      if(y>9&&y<13)put(coats,rgba)
    })
 })
 const top=(m,d)=>[...m].sort((a,b)=>b[1]-a[1])[0]?.[0]||d
 const hair=top(locks,flat.get(7,4)||0x56466cff),cloth=top(coats,0x383247ff)
 const tone=(c,k)=>parseInt(pigments((c>>>0).toString(16).padStart(8,'0').slice(0,6),a=>a*k)+'ff',16)
 const lengthY=hood?9:/浪|长发|披发/.test(part)?12:/短|碎/.test(part)?8:Math.max(8,Math.min(12,tip-(length<8?1:0)))
 const light=tone(hair,1.18),shadow=tone(hair,.7),low=tone(hair,.45),edge=0x211f35ff
 const cape=/长袍|披风|斗篷|下摆|和服|裙/.test(part)
 const glow='#'+choices[name].palette.b
 const band=/护目|绳|带|发卷|发髻/.test(part)
 flat.each((x,y,c)=>{
   let r=Math.abs(x-7),u=14-x,out=c
   if(y<=3||r>=5||y>=13||!flat.get(x-1,y)||!flat.get(x+1,y)){body.px(u,y,c);return}
   if(machine){
     out=y<10?(r===3?shadow:r<2&&y===7?glow:r===0&&y<7?light:y===6||y===8?edge:hair):c
   }else{
     let fall=lengthY-(r===4?1:0)+(braid&&r<2?2:0)
     const tufts=/翘|碎|狼|猫/.test(part)?[0,1,-1,1,0]:[0,0,-1,0,-1]
     if(!hood)fall+=tufts[r]
     if(y<=fall){
       out=y===fall?(r===4?edge:low):y===fall-1||r===4?shadow:hair
       if(hood)out=y===fall?edge:r===3||r===0&&y>6?shadow:y===4&&r>1?light:hair
       else{
         if((y===5&&r<=2||y===6&&r===3)&&x!==8)out=light
         if(y>=7&&y<fall&&(x===4||u===5&&y>7||x===8&&y>9))out=shadow
         if(braid&&r<2&&y>6)out=y===7?glow:((x+(y>>1))%3===0?low:x===7?light:hair)
         if(band&&!braid&&y===6&&r>2)out=glow
       }
     }else{
       out=y===fall+1?edge:r>=3?c:y===12?tone(cloth,.58):cloth
       if(y>fall+1&&y<12&&r===0)out=cape?tone(cloth,.65):glow
       if(y===11&&r===2&&cape)out=tone(cloth,1.25)
     }
   }
   body.px(u,y,out)
 })
}
module.exports={profile,attachBodies,attachHands,attachInk,back,choices}
