'use strict'
// Node 22+. The catalogue owns the artwork and frame timing, the cards own
// stats, masks, names and effects. Each playable card has a concrete combat
// handler, a short attack name and a deployment price for this pinball mode.
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const { Cel, readAse } = require('./cel')
const root = fs.realpathSync.native(path.resolve(__dirname, '../..'))
const design = require('../../content/角色设计/干员角色卡设计.json')
const library = require('../../content/角色素材/index.json').filter(a => a.sets?.small?.length)
const catalogue = new Map(library.map(a => [a.id,a]))
const cards = new Map(design.cards.map(c => [c.id,c]))
const {actorPlan,combat} = require('./行动参数')
const apply = process.argv.includes('--apply')
const founder = ['svrash','liskam','fang','kroos','orchid','sqrrel','durin','medic2']
const rules = {
  svrash: [18,'contact','silver_slash','弹射挥剑'],
  liskam: [18,'contact','arc_burst','接触点射'],
  fang: [8,'contact','command','弹射刺击'],
  kroos: [9,'ranged','double_shot','远程弩箭'],
  orchid: [10,'slow_cast','swift_arts','凝滞法术'],
  sqrrel: [17,'push_shot','water_push','近距水流'],
  durin: [12,'arts','power_strike','单体法术'],
  medic2: [3,'heal','heal_boost','定向治疗'],
  cast3: [3,'contact','combat_drill','机械冲撞'],
  nblade: [7,'contact','assault_order','接触斩击'],
  noirc: [12,'contact','armor_up','盾击'],
  rang: [7,'ranged','twin_arrow','对空射击'],
  '12fce': [24,'splash','fast_chant','扩散法术'],
  wyvern: [9,'contact','reinforce','弹射刺击'],
  falco: [8,'contact','twin_lance','长枪突刺'],
  melan: [13,'contact','heavy_blade','接触斩击'],
  ardign: [16,'contact','self_heal','盾击'],
  beagle: [16,'contact','provoke','盾击'],
  adnach: [9,'ranged','aimed_shot','远程弩箭'],
  lava: [27,'splash','battle_chant','扩散法术'],
  hibisc: [15,'heal','first_aid','定向治疗'],
  nights: [17,'arts','red_eyes','黑色迷雾'],
  fmout: [28,'splash','destiny','扩散法术'],
  jesica: [10,'ranged','smoke','手枪点射'],
  shotst: [10,'ranged','sunder','对空射击'],
  yuki: [23,'mortar','shuriken','重型手里剑'],
  gravel: [6,'contact','barrier','双刃突袭'],
  plosis: [15,'heal','enkephalin','群体治疗'],
  headbr: [11,'contact','war_cry','接触斧击'],
  texas: [11,'contact','sword_rain','接触斩击'],
  franka: [16,'contact','sharp_edge','接触刺击'],
  tiger: [8,'contact','soul_rend','接触拳击'],
  whitew: [17,'contact','wolf_spirit','接触挥剑'],
  angel: [12,'ranged','overload','优先对空'],
  siege: [12,'contact','vault','重锤直击'],
  ifrit: [31,'flame','scorched_earth','直线焚烧'],
  amgoat: [19,'arts','volcano','单体法术'],
  aglina: [14,'slow_cast','gravity','蓄势停火']
}
const suffix = a => a.id.split('_').at(-1)
const order = a => founder.includes(suffix(a)) ? founder.indexOf(suffix(a)) : (Object.hasOwn(rules,suffix(a))?founder.length:founder.length+1)
const pending = new Map()
const clips = {}
// Dossier text describes this board's fixed posts. Keep the original masks
// in source coordinates: PostRange expands forward ×4, sideways ×3.
const postBasics = {
  ranged:'每轮向一名敌人射击，优先对空。',
  arts:'每轮对一名敌人造成法术伤害。',
  splash:'每轮对目标及其周围1格内的敌人造成法术伤害。',
  mortar:'投掷手里剑，击中落点周围1格内的地面敌人。',
  heal:'治疗范围内生命比例最低的伤员。',
  slow_cast:'每轮造成单体法术伤害，使目标停顿0.4秒。',
  flame:'对射线内所有敌人造成法术伤害。',
  push_shot:'水流击中地面目标及其周围0.6格内的另一名地敌。'
}
const basicText = {
  liskam:'接触地敌时点射一次，分离后可再命中。两次点射至少间隔0.42秒。',
  aglina:'平时停火，开启技能后同时攻击多个目标。',
  adnach:'每轮瞄准一名敌人，优先攻击远程敌人。',
  fmout:'选取一名威胁最大的敌人，在其脚下引爆法术。',
  plosis:'优先治疗生命比例最低的伤员，一次至多治疗3人。'
}
const skills = {
  svrash:'8秒内每0.65秒挥剑，斩击前方与左右各3格的三角区域。每次至多命中6敌，造成180%物伤，可对空。自身防御降至30%。',
  liskam:'7秒内每0.7秒向前2格放电，命中至多3敌，各受180%法伤，独立有20%概率晕眩0.5秒。结束后停攻1.5秒。',
  fang:'使等待返场最久的友方提前3秒返场。无人等待时，为下一位阵亡的友方保留此次支援，最多保留1次。',
  kroos:'下次射击连发两箭，每箭造成140%物伤，间隔0.1秒。若目标提前退场，余箭落空。',
  sqrrel:'沿部署方向喷出长2格、宽1格的水柱，对所有地面敌人造成170%物伤，击退1格。首领免疫击退。',
  durin:'关联队球直击4次后，下一次法术攻击造成190%法伤。',
  rang:'下次射击锁定同一目标连发两箭，每箭造成120%物伤。',
  nblade:'令队内技力比例最低的另一位干员回复2格技力。5秒内自身直击造成140%物伤。',
  fmout:'8秒内射程延至前方3格，改为攻击范围内所有敌人，各造成170%法伤。结束后停攻3秒。',
  headbr:'3秒内同队先锋攻击与防御提高30%。每秒回复1点部署费用，先锋亲自击倒敌人再回复1点。',
  texas:'立即回复6点部署费用。向自身周围2格落下两轮剑雨，间隔0.15秒，每轮造成135%法伤并晕眩1秒。',
  plosis:'10秒内向前扩大1格治疗范围，每0.9秒治疗至多3名伤员。',
  ifrit:'6秒内在前方5格形成火带，每秒对带内地敌造成110%法伤并降低10点法抗，自身损失2%最大生命。减抗持续至离开后1秒。',
  amgoat:'高台周围立即喷发火山，之后每0.5秒喷发一次，共10次。每次随机命中至多3名不同敌人，各造成120%法伤。',
  aglina:'6秒内扩大射界，每轮命中至多5敌，各造成140%法伤并停顿0.4秒。同时增强全场击退效果。'
}
const passives = {
  svrash:'领袖　全队阵亡后的返场时间从20秒缩短至18秒。',
  hibisc:'治疗力提升　患者生命低于50%时，每次治疗额外回复攻击力8%的生命。',
  gravel:'小个子支援　首次部署回复1格技力。再部署时，令附近生命上限低于自己的一名队友防御提高10%，持续3秒。',
  fmout:'扩散术师　爆点半径1.1格，圈内敌人各受100%法伤。',
  headbr:'接敌时以斧直击一名地面敌人，分离后可再次命中。',
  texas:'接敌时拔剑直击一名地面敌人，分离后可再次命中。'
}
let changed = 0
function queue(rel, data) {
  const file = path.join(root,'game',rel)
  assert(!pending.has(file) && file.startsWith(path.join(root,'game')+path.sep))
  pending.set(file,data)
}
function png(a, src, rel, width, height) {
  assert(path.posix.dirname(src) === a.dir && !/[\\/:]/.test(a.dir) && !a.dir.startsWith('.'))
  const data = fs.readFileSync(path.join(root,'content/角色素材',src))
  assert(data.readUInt32BE(16)===width && data.readUInt32BE(20)===height && data.readUInt16BE(24)===0x0806,src)
  queue(rel,data)
}
function actor(a) {
  const { id,name,files:{small,large,cutin} } = a
  const c = cards.get(id)
  const key = suffix(a)
  const extra = combat.has(id) ? actorPlan(c) : null
  const [cost,attack_module,skill_kind,basic_label] = extra ? [extra.cost,extra.attack_module,id,extra.basic_label] : rules[key]
  assert(/^char_\d+_\w+$/.test(id) && c.name===name && c.ownership_id && c.stars>0 && c.stars<=6)
  const {active,base,wiki} = c
  assert(c.active.name.endsWith(a.skill) && a.mode===active.activation && (active.sp_cost>0 || active.recovery==="部署"))
  const role = c.deployment.includes('驻台') ? 'both' : 'squad'
  const pathBase = 'assets/actors/'+id
  const pose = 'battle/native/skill_pose/'+id
  const banner = 'battle/native/cast_banner/'+id+'.png'
  const meta = JSON.parse(fs.readFileSync(path.join(root,'content/角色素材',small.timeline),'utf8'))
  const fine = JSON.parse(fs.readFileSync(path.join(root,'content/角色素材',large.timeline),'utf8'))
  assert(meta.id===id && meta.columns===8 && meta.seconds===a.seconds)
  assert.deepEqual(meta.clips,a.sets.small)
  assert(fine.id===id && fine.columns===8)
  assert.deepEqual(fine.frameSize,[63,64])
  assert.deepEqual(fine.clips,a.sets.large)
  png(a,small.front,pathBase+'/idle.png',15,16)
  png(a,large.front,pathBase+'/portrait.png',31,32)
  png(a,large.actor,pathBase+'/large.png',504,64*Math.ceil(fine.count/8))
  png(a,small.actor,pose+'.png',248,32*Math.ceil(meta.count/8))
  png(a,small.effects,pose+'_fx.png',896,96*Math.ceil(meta.count/8))
  png(a,cutin,banner,extra?768:1536,extra?512:1024)
  // Use the same cel bounds as build.js. The bottom projected shadow is
  // deliberately excluded, including for the two short robots.
  const source = readAse(path.join(root,'content/角色素材',small.source))
  const body = new Cel(0,0,source.w,source.h)
  source.layers.forEach((l,i) => {
    if(l.visible && l.name!=='投影') body.paste(source.frames[0].cels[i])
  })
  const [x,y,r,b] = body.box
  const sprite_foot = [Math.floor((x+r)/2),b]
  const runtime = clips[id] = {center:[8+(x+r+1)/2,8+(y+b+1)/2],height:b-y+1}
  for (const move of ['idle','walk','attack','skill','hold','tired']) {
    const front = meta.clips.find(clip => clip.key==='front_'+move)
    const back = meta.clips.find(clip => clip.key==='back_'+move)
    if (!front && !back && (move==='hold'||move==='tired')) continue
    assert.deepEqual(front.ms,back.ms)
    if (move==='idle') {
      const largeIdle = fine.clips.find(clip=>clip.key==='front_idle')
      assert.deepEqual(front.ms,largeIdle.ms)
      assert.equal(front.start,largeIdle.start)
      assert(front.loop && back.loop && largeIdle.loop)
    }
    runtime[move] = {front:front.start,back:back.start,ms:front.ms,length:front.ms.reduce((u,v)=>u+v)}
    if (move==='skill') runtime.release = front.events.find(event => event.event==='release').ms
  }
  const portrait = 'res://'+pathBase+'/portrait.png'
  const range_mask = design.range_masks[wiki.base_range_id]
  assert(range_mask?.length && (!wiki.skill_range_id || design.range_masks[wiki.skill_range_id]))
  const skill_mask = design.range_masks[wiki.skill_range_id] ?? []
  const interval = base.attack_cycle.minimum_interval_s ?? (key==='aglina'?wiki.base.interval_s:0)
  const passive = (extra?null:passives[key]) ?? c.first_copy.replace(/(?:取自|依据).*$/,'').replace(/[，、,；]+$/,'。')
  const depth = Math.max(...range_mask.map(cell=>cell[0]))
  const follow = ({push_shot:1,slow_cast:2,splash:2,mortar:4,flame:5})[attack_module]??3
  const shortReach = '跟队前'+follow+'格，驻台最远前'+depth+'格。'
  const baseDesc = c.basic.split(/常态射界|射界坐标/)[0].trim()
  const basic_desc = extra ? (extra.kit.squadReach ? '跟队'+baseDesc+'驻台最远前'+depth+'格。' : baseDesc) : role==='both' ? (key==='aglina'?'':shortReach)+(basicText[key]??postBasics[attack_module]) :
    (basicText[key]??c.basic)
  const skill_desc = (extra?null:skills[key]) ?? active.effect
  if(!extra)assert(basic_desc.length<=45 && skill_desc.length<=80 && passive.length<=58,name+' 档案超长')
  return {id,ownership_id:c.ownership_id,name,short_name:name.replace(/^预备干员-(..)\(卫戍协议\)$/,"卫戍$1").replace(/^(.*)\(卫戍协议\)$/,"$1·卫").replace(/^预备干员-/,"预备").replace("暮落(集成战略)","暮落·集").replace("Miss.Christine","Christine"),class:c.profession,branch:c.branch,rarity:c.stars,
    role,deployment:role,cost,founder:!extra&&founder.includes(key),trial_operator:true,
    special:c.catalog==='模式专属',field_window:active.window,source:wiki.revision,
    attack_module,basic_label,basic_desc,hp:base.hp,atk:base.atk,def:base.def,res:base.res,interval,patrol_interval:wiki.base.interval_s,
    range_mask,skill_mask,skill:a.skill,skill_kind,passive,skill_desc,
    sp_cost:active.sp_cost,initial_sp:active.initial_sp,recovery:active.recovery,
    activation:active.activation.startsWith('手动')?'手动':'自动',duration:a.seconds,
    duplicates:c.duplicates,sprite:'res://'+pathBase+'/idle.png',sprite_foot,
    face:portrait,portrait,full_art:portrait,cutin:'res://'+banner,...extra}
}
assert.equal(catalogue.size,library.length)
assert.deepEqual(library.filter(a=>!combat.has(a.id)).map(suffix).sort(),Object.keys(rules).sort())
assert.deepEqual([...catalogue.keys()].sort(),[...cards.keys()].sort())
assert.equal(catalogue.size,473)
assert.equal(combat.size,435)
const roster = library.sort((a,b)=>order(a)-order(b)).map(actor)
for (const [file,value] of [['battle/native/skill_pose/clips.json',clips],['assets/roster.json',roster]])
  queue(file,Buffer.from(JSON.stringify(value,null,2)+'\n'))
for (const [file,data] of pending) {
  if(fs.existsSync(file)){
    assert(fs.realpathSync.native(file)===file && fs.lstatSync(file).nlink===1)
    if(fs.readFileSync(file).equals(data)) continue
  }
  changed++
  if (apply){
    fs.mkdirSync(path.dirname(file),{recursive:true})
    assert(fs.realpathSync.native(path.dirname(file))===path.dirname(file))
    fs.writeFileSync(file,data)
  } else console.log('差异 '+path.relative(root,file))
}
console.log('名单 '+roster.length+' 人，动作、特效与立绘等 '+pending.size+' 项，'+(apply?'更新':'差异')+' '+changed+' 项。')
if (!apply && changed) process.exitCode = 1
