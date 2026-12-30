'use strict'
// Usage: node 人事索引.js [--apply]. Read only the project's approved cards
// and their original attribution. The game never requires an external index.
const fs=require('fs'),path=require('path'),assert=require('assert/strict')
const root=path.resolve(__dirname,'../..')
const read=rel=>fs.readFileSync(path.join(root,rel),'utf8')
const actors=JSON.parse(read('game/assets/roster.json'))
const art=new Map(JSON.parse(read('content/角色素材/index.json')).map(x=>[x.id,x]))
const squads=new Map(read('content/角色设计/阵营归属.tsv').trimEnd().split(/\r?\n/).slice(1).map(line=>{
 const [id,name,...org]=line.split('\t')
 return [id,org.filter(Boolean)]
}))
const aliases={
 rhodes:'罗德岛',reserve1:'预备行动组A1',reserve4:'预备行动组A4',reserve6:'预备行动组A6',columbia:'哥伦比亚',
 blacksteel:'黑钢国际',laterano:'拉特兰',victoria:'维多利亚',sami:'萨米',kazimierz:'卡西米尔',higashi:'东国',
 kjerag:'谢拉格',karlan:'喀兰贸易',sweep:'SWEEP',sargon:'萨尔贡',lungmen:'龙门',ursus:'乌萨斯',
 student:'乌萨斯学生自治团',egir:'阿戈尔',leithanien:'莱塔尼亚',bolivar:'玻利瓦尔',siracusa:'叙拉古',
 yan:'炎国',minos:'米诺斯',iberia:'伊比利亚',penguin:'企鹅物流',glasgow:'格拉斯哥帮',rhine:'莱茵生命',
 followers:'使徒',lgd:'龙门近卫局',abyssal:'深海猎人',siesta:'汐斯塔',elite:'精英干员',lee:'鲤氏侦探事务所',
 sui:'岁',babel:'巴别塔',rainbow:'彩虹小队',pinus:'红松骑士团',tara:'塔拉',action4:'行动组A4',
 rim:'边境',laios:'莱欧斯小队',mujica:'Ave Mujica',sees:'SEES',chiave:'贾维团伙'
}
const result={},pop={}
for(const row of actors){
 const {id,name,kit:k={},move:m={}}=row
 const a=art.get(id)
 assert(a && a.id===id && squads.has(id),name)
 const affiliation=squads.get(id).flatMap(q=>[q,aliases[q]||'']).filter(Boolean)
 const t=[row.basic_desc,row.passive,row.skill_desc].join(' ')
 const mods=new Set(Object.keys(k).concat(Object.keys(m)))
 const any=(...tags)=>tags.some(key=>mods.has(key))
 const tags=[]
 function include(label,match){if(match){tags.push(label);pop[label]=(pop[label]||0)+1}}
 include('治疗',row.attack_module==='heal'||any('heal','farHeal','selfHeal','drone','regen','leech')||/治疗|自愈|每秒回[复覆].{0,10}生命|生命回复/.test(t))
 include('防护',any('shield')||/护盾|屏障|庇护|物法减伤|法术减伤|免伤/.test(t))
 include('控制',any('slow','stun','halt','bind','silence','freeze','tremble')||/晕眩|停顿|减速|束缚|沉默|冻结|眩晕|寒冷/.test(t))
 include('位移',any('push','pull','hook')||/拉近|拉动|推动|击退|推开|位移|牵引|推离|拽回|拖向/.test(t))
 include('法伤',any('arts','mixed')||/法伤|法术伤害|术伤/.test(row.skill_desc+' '+row.basic_desc))
 include('削弱',any('reduceArmor','reduceRes','vulnerable','shred','fragile','steal','flatRes')||/破甲|脆弱|削甲|削弱|易伤|降低.{0,5}(防御|法抗)|减抗/.test(t))
 include('召唤',any('pets','summon','puppet','drone','turrets','turret','outpost','mine','mines','obelisk','beacon')||/召唤|放置|布设|召出|部署装置/.test(t))
 include('多段',m.hits>1||k.hits>1||/连发|两箭|两段|多段|三段|二连|三连|连击|连射|两轮|三轮/.test(row.skill_desc))
 include('费用',any('dp','bounty','hitDP','secondDP','dpFlow')||/部署费|费用|消耗.{0,3}费|返还.{0,5}费|回费/.test(t))
 include('技力',any('sp','healSP','neighbor','feed')||/技力|充能/.test(t))
 include('持续',Number(row.duration)>0)
 include('弹药',any('ammo')||/弹药|子弹|装填|弹匣/.test(row.skill_desc))
 const text=[row.name,row.short_name,a.english,a.number||'',a.id,a.code,row.class,row.branch,row.skill,row.basic_label,row.activation,row.recovery,row.deployment==='both'?'远程 高台 驻台 随队':'地面 随队',row.special?'支援 借调':'',row.founder?'初始 首发':'',...affiliation,...tags].join(' ').toLowerCase()
 assert(!result[id])
 result[id]={english:a.english||'',tags,text}
}
assert.equal(Object.keys(result).length,473)
const output='game/assets/personnel.json'
const data=JSON.stringify(result)+'\n'
if(process.argv.includes('--apply'))fs.writeFileSync(path.join(root,output),data)
else assert.equal(read(output),data,'名册、动作来源或阵营映射变更，请重新生成')
console.log(actors.length, 'cards',pop)
