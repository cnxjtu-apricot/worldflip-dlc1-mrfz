'use strict'
// Resolve the designer's boards before exporting. Runtime never parses prose,
// never assigns a move by index and never guesses a missing operator.
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict')
function table(name) {
  return new Map(fs.readFileSync(path.join(__dirname,'../../content/角色设计',name+'.tsv'),'utf8').trimEnd().split(/\r?\n/).slice(1).map(line=>{
    const [id,...cells]=line.split('\t')
    return [id,cells]
  }))
}
const combat=table('战斗分镜'), art=table('动作分镜')
const branches={}
function add(names,tag,skill,features='') {
  for(let n of names.split(' ')) {
    assert(!branches[n],n)
    branches[n]=[tag,skill,features]
  }
}
add('医师 行医 守望者','heal','单体治疗','heal:100')
add('群愈师','heal','群体治疗','heal:100,n:3')
add('链愈师','heal','跳跃治疗','heal:100,n:3,chainHeal:85')
add('疗养师','heal','远距治疗','heal:100,farHeal:80')
add('尖兵 冲锋手 无畏者 铁卫 守护者 领主 斗士 执旗手 驭法铁卫 行商 哨戒铁卫 工匠 要塞 情报官 巡空者 本源铁卫 本源近卫 策士 佣兵 调度者','contact','接触攻击','contact')
add('教官','contact','协同鞭击','coach:115')
add('阵地射手 重射手 猎手 游击手 裂空炮手','ranged','定向射击','ranged')
add('强攻手 重剑手','contact','横扫','r:0.8,n:2')
add('术战者','contact','法术剑','arts')
add('钩索师','ranged','飞钩','ranged')
add('中坚术师 召唤师 削弱者 护佑者 巫役 本源术师 炼金师 塑灵术师','arts','单体法术','arts')
add('凝滞师','slow_cast','凝滞法术','arts,halt:0.4')
add('速射手','ranged','对空射击','air')
add('炮手','mortar','炮击','ground,r:1')
add('扩散术师 轰击术师','splash','范围法术','arts,r:1')
add('处决者','contact','快速切入','rejoin:10')
add('不屈者','contact','防守反击','private')
add('神射手','ranged','精准狙击','pick:weak')
add('吟游者','heal','歌声','song:10')
add('伏击客','contact','近身扫击','r:1,n:99')
add('推击手','push_shot','击退射击','ground,n:2')
add('剑豪','contact','二连斩','hits:2,gap:0.08')
add('武者','contact','汲取斩','private,selfHeal:3')
add('散射手','ranged','近距散射','close:150,n:99')
add('怪杰','ranged','药剂弹','drain:3')
add('链术师','arts','跳跃法术','arts,chain:3,fade:85,halt:0.3')
add('攻城手','ranged','重弩','pick:heavy')
add('驭械术师','arts','浮游单元','arts,unit:1')
add('阵法术师','arts','阵地法术','arts,closed,n:99')
add('决战者','contact','交战蓄力','duel')
add('投掷手','ranged','回程投射','ret:40')
add('陷阱师','ranged','布雷射击','ranged')
add('战术家','ranged','战术支援','pets:1,petDmg:45')
add('秘术师','arts','蓄能法术','arts,bank:3')
add('傀儡师','contact','替身近战','puppet:5')
add('解放者','contact','蓄力拔刀','closed,liberate')
add('收割者','contact','收割圆扫','private,r:1,n:99,harvest:3')
add('咒愈师','arts','汲取治疗','arts,leech:50')
add('回环射手','ranged','回旋镖','ret:40')
add('撼地者','contact','波及重击','r:1,secondary:50')
function pack(line) {
  if(!line)return {}
  const t={}
  for(const token of line.split(',')){
    const [k,v,more]=token.split(':')
    assert(/^[A-Za-z][A-Za-z0-9]*$/.test(k) && !Object.hasOwn(t,k) && !more,'重复或无效参数 '+token+' '+line)
    t[k]=v===undefined?true:Number.isFinite(Number(v))?+v:v
  }
  return t
}
function actorPlan(c) {
  const {id,name,active,branch,base}=c
  assert(combat.has(id)&&art.has(id),name+' 无分镜')
  assert(branches[branch],name+' 分支 '+branch)
  const [operator,dp,passive,skill]=combat.get(id)
  const [model,gear,effect,color]=art.get(id)
  assert(operator===model&&model===name&&/^\d+$/.test(dp),name+' 归属')
  const [attack_module,basic_label,trait]=branches[branch]
  const kit={...pack(trait),...pack(passive)}
  const move=pack(skill)
  const duration=move.span??Number((active.window.match(/(\d+(?:\.\d+)?)秒/)??[])[1]??0)
  assert(c.deployment.includes('驻台')===(attack_module!=='contact'),name+' 部署方式')
  assert(active.sp_cost>0 || active.recovery==='部署',name+' 技力')
  assert(Number.isFinite(duration)&&duration>=0,name+' 时长')
  const price=Number(dp)
  const interval=base.attack_cycle.minimum_interval_s??(attack_module==='contact'?0:c.wiki.base.interval_s)
  assert(interval>=0&&(attack_module==='contact'||interval>0),name+' 攻击间隔')
  return {cost:price,attack_module,basic_label,interval,natural_interval:c.wiki.base.interval_s,kit,move,gear,effect,palette:'#'+color,duration,skill_kind:id}
}
module.exports={actorPlan,combat,art,branches,pack}
