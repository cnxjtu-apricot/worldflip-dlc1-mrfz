'use strict'
const {plane,gear}=require('./props')

// Primary fist (x, y, orientation), then the free or supporting fist.
// Positions are in native drawing space before the body gesture is applied.
// Positive rotations go clockwise. Every release is centered on a named key.
const pose={
  rest:   [10,11.8,-54,4.5,11.9,-132],
  tuck:   [8.6,11.8,-137,5,11.3,-169],
  limp:   [9.7,12.2,33,4.8,12.3,154],
  bend:   [8.8,11.5,7,6.3,11.4,171],
  tuckup: [10.4,10.5,-69,4.9,10.7,-118],
  low:    [10.1,11.6,17,4,12.2,171],
  reach:  [11.6,9.6,-31,3,11.2,-146],
  wave:   [10,11.8,-61,3,6.6,-114],
  greet:  [10,11.5,-55,1.9,7.3,-149],
  bow:    [10.3,11.6,-22,6.2,10.3,-124],
  salute: [10,11.7,-47,4,6.16,-123],
  listen: [10.3,12.1,-48,3.09,8.4,-129],
  heart:  [9.45,11.5,-68,6.62,10.21,-115],
  both:   [9,10.8,-74,6.1,10.7,-111],
  cheer:  [10.82,7,-65,3,7.3,-115],
  // A complete reverse swing, overhead, outward key, follow-through and catch.
  draw:   [6.5,11.74,-164,4.6,11.8,161],
  coil:   [5.35,8.26,-139,3.2,9.51,157],
  high:   [5.05,5.38,-114,5.41,10.03,-85],
  pivot:  [10.4,8.6,-54,4,10,-135],
  slash:  [12.1,10,-9,2.83,10.4,150],
  sweep:  [12.67,11.27,23,3.13,11.6,161],
  back:   [11.1,10,-44,4.4,11.7,-138],
  upper:  [11.44,9.2,-59,3.57,11,189],
  lowcut: [12.06,11.5,8.8,3.,10.4,-160],
  cross:  [10.41,10.78,-119,4.1,10.8,-46],
  xcut:   [11.67,9.6,-25,4.,11.4,186],
  reverse:[9.7,11.7,36,8.37,10.5,-6],
  // Polearms and thrusts.
  atside: [10.39,11.47,-79,4.48,11.65,-99],
  brace:  [8.5,11.62,-22,6.15,12.47,162],
  pull:   [7.34,10.71,3,4.2,10.52,-138],
  poke:   [12.23,10.12,-4,9.3,10.25,-150],
  pierce: [12.5,9.25,-18,10.03,10.08,-163],
  recoil: [9.25,11.1,9,6.32,10.71,-145],
  order:  [11.3,7.8,-71,4.81,9.2,-138],
  hail:   [11.34,7.16,-77,3.33,8.86,-146],
  raise:  [9.45,8.3,-92,5.7,11,-128],
  axeup:  [3.23,6.05,-141,8.39,10.7,-162],
  hammer: [11.19,11.28,13,8.47,10.63,-151],
  sink:   [10.63,11.47,22,8.11,10.49,-139],
  // Archers. The support hand moves from string to nock and back.
  sling:  [9.74,11.46,43,4.69,11.5,-119],
  nock:   [10.06,10.72,13,7.2,10.33,-101],
  sight:  [11.28,10.1,-8,7.62,10.64,-102],
  drawstring:[12,9.6,-4,6.62,9.98,-87],
  loose:  [13.43,9.54,-4,5,9.68,-135],
  twin:   [13.39,9.49,-10,4.62,9.81,-147],
  reset:  [11.52,9,-15,6.22,10.9,-153],
  // Flat and raised supporting holds.
  stow:   [8.62,11.91,25,10.76,12.88,-114],
  aim:    [8.27,10.08,-6,10.81,10.12,-110],
  fire:   [10.82,9.95,-1,12.33,10.39,-114],
  fire2:  [10.26,9.48,-5,12.47,9.97,-103],
  kick:   [8.46,9.41,-16,10.62,9,-121],
  vent:   [9.67,11.7,31,2.77,8.21,-123],
  // Shields. The shield hand leads and the far arm follows a separate rhythm.
  guard:  [11.57,11.36,-4,4.5,12,136],
  fold:   [9.36,11.18,-11,5.91,11.6,162],
  block:  [11.44,10.28,-8,3.92,11.12,179],
  bash:   [13.3,10.55,7,3.,10.9,191],
  press:  [12.38,10.89,4,3.5,11.36,174],
  kneel:  [10.31,11.78,6,5.53,11.77,168],
  rejoice:[11.75,11.,12,2.66,7,-115],
  check:  [11.4,11.13,12,4.3,6.52,-123],
  // Staff, folio and thrown stars.
  sweepin:[8.93,11.3,-56,7.19,10.7,-129],
  focus:  [10.31,9.82,-29,5.62,10.17,-133],
  lift:   [10.47,8.27,-71,4.68,9.92,-92],
  spell:  [12.13,10.19,-17,4.07,11.7,-124],
  burst:  [11.66,8.37,-52,2.71,10.31,-155],
  spread: [13.19,9.47,-36,1.83,9.01,-133],
  highorb:[11.86,6.52,-71,3.63,8.51,-154],
  fan:    [11.34,9.77,-17,3.14,9.,-157],
  drop:   [10.1,12.5,25,4,12.22,172],
  spin:   [10.86,9.4,39,4.43,11.7,189],
  gather: [12.36,4.31,-17,5.62,9.,-109],
  throw:  [13.2,10.27,0,3.11,11.3,-134],
  empty:  [12.6,11,32,3.38,12.1,-149],
  catch:  [11.57,9.,68,4.58,10.9,-127],
  // Paired claws.
  fists:  [10.73,11.17,-40,4.49,11.77,-137],
  box:    [10.6,10.1,-67,5.66,10.32,-82],
  hook:   [13.58,9.65,-14,4.11,10.28,-123],
  straight:[13.62,10.65,-1,5.88,11.2,-96],
  crossjab:[9.78,11.35,-63,9.73,9.69,-8],
  // Castle's bumper, optical sensor and side tray pivot on the chassis.
  park:   [9.36,8.55,1,7,9,0],
  lock:   [8.32,8.94,7,7,9,0],
  thrust: [13.76,8.39,-3,7,9,0],
  spring: [12.57,7.55,-11,7,9,0],
  search: [10.52,8.11,-21,7,9,0],
  nod:    [10.52,9.68,17,7,9,0],
}
const travel = {
  cut:    ['rest low rest tuckup','draw pivot back','tuckup tuck limp','limp tuck limp limp','back low limp'],
  dual:   ['rest low rest back','cross xcut sweep','cross tuckup low','fists low limp limp','cross low limp'],
  pole:   ['atside rest atside tuckup','brace poke recoil','brace recoil low','rest low limp limp','recoil low low'],
  bow:    ['sling nock sling sight','nock sight reset','sight nock sling','sling low limp limp','reset nock sling'],
  ranged: ['stow aim stow bend','stow aim kick','aim kick stow','stow bend limp limp','kick stow stow'],
  guard:  ['guard press guard block','kneel bash press','block fold kneel','guard fold kneel kneel','press fold kneel'],
  arts:   ['rest low rest tuckup','focus burst spell','focus sweepin low','rest low drop drop','drop limp rest'],
  fists:  ['fists box fists tuckup','box hook fists','fists box low','fists low limp limp','box limp limp'],
  bot:    ['park search park nod','lock spring park','lock nod park','park nod lock nod','lock nod park'],
  snow:   ['rest spin rest catch','spin gather catch','rest spin tuck','rest tuck limp limp','spin rest limp'],
}
const rows={}
function kit(name,style,main,off,swatches,ready,basic,skill,hold,victory,deploy,idle='rest rest heart heart rest rest'){
  const [walk,launch,hurt,down,tired]=travel[style]
  const [coat,shade,cuff,glove,accent]=swatches.split(' ').map(c=>'#'+c)
  const clips={idle,walk,launch,hurt,down,tired,ready,attack:basic,skill,hold,victory,deploy}
  rows[name]={style,main,off,coat,shade,cuff,glove,accent,clips:Object.fromEntries(Object.entries(clips).map(([k,v])=>[k,v.split(' ')]))}
}
// An operator's attack, release and celebration are independent gesture tracks.
kit('Castle-3','bot','castle',null,'756854 352e37 c9ad75 8f7e69 ff853d',
  'park search','park lock lock thrust spring park','park search lock thrust spring thrust nod park','lock search spring search',
  'park nod search spring nod park','nod lock search park','park park search search nod park')
kit('夜刀','cut','mist',null,'514c69 231f38 37affe f5d5c0 58c8fa',
  'tuck draw','tuck draw pivot slash sweep tuck','tuck draw high slash sweep upper salute tuck','tuckup back slash back',
  'low back salute salute heart tuck','tuck draw back tuck','tuck tuck listen salute listen tuck')
kit('黑角','guard','noir',null,'37364b 1b1d31 21aaff 56bde3 1985d7',
  'guard block','guard fold block bash press guard','guard kneel fold bash press block press guard','block press block fold',
  'guard block check check block guard','kneel fold block guard','guard guard heart heart guard guard')
kit('巡林者','bow','ranger',null,'3a374c 1b1b2e 48b1e6 e7dbce 68c6ee',
  'nock sight','sling sight drawstring loose reset sling','sling sight drawstring loose drawstring twin reset sling','nock sight drawstring sight',
  'sling nock salute salute heart sling','sling nock sight sling','sling sling heart heart sling sling')
kit('12F','arts','ember',null,'434059 1e1c2c bcc3dc 333345 ff9145',
  'sweepin focus','rest sweepin focus spell low rest','rest sweepin lift burst spell focus sweepin rest','sweepin lift focus spell',
  'rest heart bow bow heart rest','low focus lift rest','rest sweepin heart heart rest rest')
kit('香草','pole','rally',null,'5e7972 273644 9ca890 f4d5b4 fbcf54',
  'atside brace','atside brace pull poke recoil atside','atside brace raise order hail reach tuckup atside','atside brace poke back',
  'atside rest greet wave heart atside','low raise hail atside','atside atside listen heart atside atside')
kit('翎羽','pole','plume',null,'403951 201d2e f3eee8 453b49 dd9d4a',
  'brace pull','atside low pull pierce recoil atside','atside brace pull poke recoil pierce back atside','brace pull pierce brace',
  'atside raise salute salute bow atside','brace pull raise atside','atside atside salute salute listen atside')
kit('玫兰莎','cut','violet',null,'442848 211d2f c66591 272334 e64885',
  'tuck high','rest draw pivot slash sweep rest','tuck coil high slash sweep lowcut back rest','rest high slash back',
  'rest tuck heart bow heart rest','tuck draw pivot rest','rest rest heart both heart rest')
kit('卡缇','guard','cardi',null,'dce7f6 343658 5181c2 f6dccb 91eaff',
  'guard kneel','guard kneel fold bash press guard','guard block kneel fold block press rejoice guard','fold block press block',
  'guard check rejoice cheer rejoice guard','kneel block rejoice guard','guard guard listen salute listen guard')
kit('米格鲁','guard','beagle','short','474353 262237 d8c4b3 302b34 d87c46',
  'guard block','guard fold block bash press guard','guard kneel fold press block bash press guard','guard block press block',
  'guard block fold check block guard','kneel fold press guard','guard guard heart heart guard guard')
kit('安德切尔','ranged','archer',null,'f4f2ff 35314a 9a95bc 37344d fde098',
  'stow aim','stow bend aim fire kick stow','stow bend aim fire kick fire2 aim stow','aim fire kick aim',
  'stow aim wave greet heart stow','stow aim fire2 stow','stow stow listen heart stow stow')
kit('炎熔','arts','emberknife','book','514259 2b2137 bb5e78 39263d ea4750',
  'sweepin focus','rest sweepin pivot spell back rest','sweepin focus lift spread fan spell low rest','focus lift burst spell',
  'rest tuck wave greet heart rest','low sweepin reach rest','rest rest listen listen heart rest')
kit('芙蓉','arts','sun',null,'6492c6 323757 c5e2f9 fce3d9 6cddde',
  'rest lift','rest sweepin lift spell focus rest','rest sweepin focus burst lift spell focus rest','rest focus lift spell',
  'rest heart wave greet wave rest','rest sweepin wave rest','rest heart both both heart rest')
kit('夜烟','arts','smoke',null,'4b4357 271f32 a39287 302837 eb3f50',
  'rest focus','rest sweepin lift spell focus rest','sweepin focus lift fan spread burst spell rest','focus highorb fan focus',
  'rest listen wave greet bow rest','sweepin focus spread rest','rest listen salute listen heart rest')
kit('远山','arts','fate','cards','602538 271929 bb8869 f7ded2 eb7c80',
  'rest sweepin','rest focus lift spell focus rest','rest sweepin highorb spread fan burst focus rest','focus burst spread fan',
  'rest heart bow bow sweepin rest','low sweepin fan rest','rest heart listen heart heart rest')
kit('杰西卡','ranged','cat',null,'48545b 242d38 85969c 333b43 a0dbaf',
  'stow aim','stow bend aim fire kick stow','stow listen vent fire kick aim fire2 stow','bend aim fire kick',
  'stow listen salute salute listen stow','stow bend aim stow','stow listen listen salute listen stow')
kit('流星','bow','forest',null,'654f41 322d39 b3a494 443846 d77d4c',
  'sling nock','sling sight drawstring loose reset sling','sling nock drawstring twin reset sight nock sling','sight drawstring loose reset',
  'sling nock greet wave bow sling','sling sight nock sling','sling sling heart heart rest sling')
kit('白雪','snow','star',null,'454459 202131 c0c7e0 eceff3 b3f4fe',
  'rest spin','rest spin gather throw empty rest','rest spin gather throw empty empty catch rest','spin gather throw catch',
  'rest spin catch gather catch rest','rest gather spin rest','rest rest listen heart rest rest')
kit('砾','dual','short','short','6e514d 382f39 b8c2c8 4b3b3e 7bdecd',
  'fists cross','fists cross high xcut reverse fists','fists tuck cross xcut reverse cross back fists','fists cross xcut cross',
  'fists back heart bow wave fists','tuck cross xcut fists','rest listen salute heart heart rest')
kit('白面鸮','arts','owl',null,'f0f3fc 4d4d64 ffad44 3f3e52 ffa333',
  'sweepin focus','rest sweepin lift spell low rest','sweepin focus lift burst spread fan focus rest','focus burst lift spell',
  'rest heart bow bow heart rest','low lift focus rest','rest rest heart heart both rest')
kit('凛冬','pole','winter',null,'63464a 25222f bd343d 322c38 d84450',
  'brace axeup','rest tuckup axeup slash sweep rest','rest tuckup axeup hail order raise back rest','raise focus slash back',
  'rest brace raise hail raise rest','low brace reach rest','rest rest heart listen heart rest')
kit('德克萨斯','dual','amber','amber','343446 211d30 bd3b3d 322e42 fca746',
  'tuck cross','rest tuck pivot slash reverse rest','rest draw cross hail xcut reverse low rest','cross xcut reverse cross',
  'rest cross back heart bow rest','tuck cross back rest','rest rest heart heart listen rest')
kit('芙兰卡','cut','wire',null,'54566a 252333 f69436 44323a ffa051',
  'rest brace','rest brace pull poke recoil rest','rest coil pivot pierce recoil poke back rest','brace pull poke back',
  'rest back salute bow heart rest','low back bow rest','rest rest listen heart heart rest')
kit('因陀罗','fists','tiger','tiger','434449 202030 a8a290 393845 70e4c5',
  'fists box','fists box pull straight box fists','fists box pull hook crossjab straight box fists','box hook crossjab fists',
  'fists box cheer cheer box fists','low box hook fists','fists heart both heart fists fists')
kit('拉普兰德','dual','fang','fang','373742 211f30 d1caca 262336 d2e9ff',
  'cross tuck','rest cross high slash sweep rest','rest coil cross xcut reverse upper lowcut rest','cross xcut reverse upper',
  'rest cross cheer spread cross rest','tuck cross xcut rest','rest listen heart listen rest rest')
kit('能天使','ranged','angel',null,'f3ecdf 353048 c84e55 342d3a fff1a3',
  'stow aim','stow bend aim fire kick stow','stow bend aim fire fire2 fire fire2 fire','aim fire fire2 aim',
  'stow aim greet wave greet stow','stow aim kick stow','stow listen salute listen heart stow')
kit('推进之王','pole','lion',null,'48434a 231d2a fff3ca 322936 edb454',
  'brace axeup','rest tuckup axeup hammer sink rest','rest tuckup axeup hammer sink recoil raise rest','rest brace hammer back',
  'rest brace raise hail salute rest','low brace raise rest','rest rest heart listen heart rest')
kit('伊芙利特','ranged','burn',null,'e8dccb 3a3040 e97d43 564554 ff8542',
  'stow aim','stow bend aim fire kick stow','stow bend aim fire kick fire2 fire stow','fire fire2 fire aim',
  'stow bend cheer wave vent stow','stow bend vent stow','stow rest listen salute listen stow')
kit('艾雅法拉','arts','volcano',null,'dbd5de 572f43 c24e55 ffe2cd fe644d',
  'sweepin focus','rest sweepin lift spell focus rest','rest sweepin focus highorb burst spread lift rest','focus lift burst lift',
  'rest heart salute wave heart rest','rest sweepin lift rest','rest heart both listen heart rest')
kit('安洁莉娜','arts','orbit',null,'d3c5bd 492c38 cb6852 49363c f78a9a',
  'sweepin lift','rest sweepin focus spell lift rest','rest sweepin focus highorb spread burst fan rest','focus lift highorb lift',
  'rest greet cheer wave greet rest','low lift burst rest','rest heart listen salute listen rest')

require('./storyboards').attachHands(rows)
// Keep hands separate from the forearm and item. The opposite hand moves
// behind the body on a rear pose unless it reaches across to the prop.
function sleeve(layer,pt,p,base,hand,s,away) {
  const [bx,by]=base,[wx,wy]=hand
  const fore=wx>bx,up=wy<by-.65,wide=p.style==='arts'||p.style==='guard'
  const elbow=[bx+(wx-bx)*.48+(fore?-.18:.16),by+(wy-by)*(up?.24:.57)+(up?.72:.52)]
  const cuff=[elbow[0]+(wx-elbow[0])*.72,elbow[1]+(wy-elbow[1])*.72]
  const line=(a,b,c,w)=>layer.line(...pt(...a),...pt(...b),c,Math.max(1,Math.round(s*w)))
  line(base,elbow,p.shade,wide?2.27:1.96)
  line(elbow,hand,p.shade,wide?2.16:1.8)
  line(base,elbow,away?p.shade:p.coat,wide?1.55:1.14)
  line(elbow,cuff,p.coat,wide?1.39:1.14)
  line(cuff,hand,p.cuff,.81)
  if(s===2) {
    const [ex,ey]=pt(...elbow),[tx,ty]=pt(...hand)
    layer.px(ex,ey-1,away?p.coat:p.cuff)
    layer.rect(tx-1,ty,3,2,p.shade)
    layer.px(tx+(away?-1:1),ty+1,p.glove)
  }
  layer.px(...pt(...hand),p.glove)
}
function harness(p,pt,rest,x,y,back,s,key) {
  const path=(c,width,...pts)=>{for(let i=2;i<pts.length;i+=2)rest.line(...pt(pts[i-2],pts[i-1]),...pt(pts[i],pts[i+1]),c,Math.max(1,Math.round(s*width)))}
  if(p.main==='burn'){
    const lag=key==='fire'||key==='fire2'?.66:0
    path('#291f33',1.22,3,8,2.1,10,2.63,13,4,14.05,6.66+lag,14.43,x-1,y+.66)
    path('#ad8273',.56,2.16,10.52,2.9,13,4.16,13.85)
    path('#353043',2.5,2.3,6.52,2.69,10.25)
    path('#b8927b',1.06,2.35,6.67,2.76,9.12)
    path('#e9d3ae',.68,1.76,7.69,3.3,7.69)
  }else if(p.main==='mist'||p.main==='violet'){
    path('#252138',1.31,6.4,11,1.64,14.5)
    path(p.cuff,.59,2.13,13.98,1.51,14.47)
  }else if(p.main==='ranger'){
    path('#343342',2.32,2.26,7.86,2.64,13.52)
    path('#c0c7d4',.81,2.39,7.74,1.84,5.19)
    path('#877b6e',.75,3.52,7.48,2.99,5.53)
  }else if(p.main==='winter'){
    path('#752840',1.23,5.44,9,2.82,9.47,.5,8.91,-1,9.27)
    path('#c0474a',.62,4.62,8.72,3.02,8.93,.16,8.58)
  }else if(p.main==='orbit'&&back){
    path('#442a31',2.76,4.18,11.81,7.7,11.18)
    path('#aa5549',1.32,4.2,10.8,7.68,10.25)
    rest.px(...pt(5.95,11.44),'#f1bf76')
  }
}
function ram(p,pt,layers,key,coords,hot) {
  const {hand,gear:top,rear,s}=layers
  const [x,y,a]=coords
  const ax=pt(7,8.2),b=pt(x,y)
  rear.line(...pt(2,8.9),...ax,'#443745',2*s)
  top.line(...ax,...b,'#292735',2*s)
  top.line(...pt(7.13,7.94),...pt(x,y-.22),'#ad9875',s)
  const w=plane(top,pt,x,y,a,s)
  const tip=gear(w,'castle',p.accent,key,hot)
  hand.px(...ax,'#ded2be')
  hand.px(...pt(8.,8.63),'#6b5b4d')
  if(hot)hand.px(...pt(9,8.21),'#ffd664')
  return tip
}

module.exports = function arms(args) {
  const {name,move,back,s,hand,rear,gear:front,dx=0,dy=0,f}=args
  const p=rows[name]
  if(!p||!p.clips[move])throw new Error('Missing pose for '+name+'/'+move)
  const key=p.clips[move][Math.min(f,p.clips[move].length-1)]
  const [x,y,a,u,v,b]=pose[key]
  const pt=(x,y)=>[Math.round(x*s+dx+(s===2?.5:0)),Math.round(y*s+dy)]
  const grip=pt(x,y)
  const hot=move==='hold'||(move==='skill'&&f>=2&&f<=6)
  const wave=['wave','greet','cheer','listen','salute','check','heart','bow','rejoice'].includes(key)
  if(move==='idle'){
    // The original silhouette is untouched at both ends of the breathing loop.
    if(f>0&&f<5&&wave&&p.style!=='bot')sleeve(back?rear:hand,pt,p,[4.89,10.2],[u,v],s,false)
    return {grip,tip:grip}
  }
  if(p.style==='bot')return {grip,tip:ram(p,pt,args,key,pose[key],hot)}
  let support=[u,v]
  const t=a*Math.PI/180
  const onHandle=(distance,off)=>[x+distance*Math.cos(t)-off*Math.sin(t),y+distance*Math.sin(t)+off*Math.cos(t)]
  if(!wave&&p.style==='ranged')support=onHandle(p.main==='cat'?.79:2.41,.55)
  if(!wave&&p.style==='pole'&&!['order','raise','hail','atside'].includes(key))support=onHandle(-2.69,.2)
  const remote=back||p.style==='dual'||p.style==='guard'||p.style==='fists'
  const cast=move==='skill'||move==='attack'||move==='hold'
  harness(p,pt,rear,x,y,back,s,key)
  sleeve(remote?rear:hand,pt,p,[back?5.07:4.6,10],support,s,true)
  if(p.off&&!wave) {
    const reach=key==='reverse'||key==='crossjab'||key==='cross'||p.off==='book'||p.off==='cards'
    const over=reach&&!back?front:rear
    gear(plane(over,pt,support[0],support[1],b,s),p.off,p.accent,key,hot)
  }
  let tip
  if(p.main==='star'&&(key==='throw'||key==='empty')){
    // The travelling shuriken belongs solely to the trail pass.
    tip=pt(x+1,y)
  }else{
    const raised=key==='coil'||key==='axeup'||key==='high'||key==='draw'||key==='tuck'||key==='gather'
    const layer=raised||back&&!cast&&!['bash','poke','order','spring'].includes(key)?rear:front
    // Keep the longest blades and extended tail entirely inside both sizes.
    const length=({great:.78,glaive:.8,spear:.8,scythe:.8,tail:.52,saber:.8,club:.78,cleaver:.78,katana:.78,scissors:.78,cane:.78})[p.main]||1
    const mount=length===1?pt:(u,v)=>pt(x+(u-x)*length,y+(v-y)*length)
    const w=plane(layer,mount,x,y,a,s)
    tip=gear(w,p.main,p.accent,key==='drawstring'?'draw':key,hot)
  }
  const hidden=p.style==='guard'
  const near=hidden||['axeup','coil','high','gather'].includes(key)||back&&key==='cross'?rear:hand
  sleeve(near,pt,p,[back?9.19:9.8,10.22],[x,y],s,false)
  if(p.style==='pole'||p.style==='ranged')hand.px(...pt(...support),p.glove)
  if(p.main==='tiger'&&key==='crossjab')tip=plane(front,pt,u,v,b,s).to(3.5,-.5)
  return {grip,tip}
}

