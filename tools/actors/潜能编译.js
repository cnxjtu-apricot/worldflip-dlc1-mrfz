'use strict'
// 原词条、执行语句和持久角色 ID 共存于同一行。编译时只读取本项目的本地规则。
// 玩家存档和下载内容不参与编译。发行包只运行预编译 GDScript。
const fs=require('fs'),path=require('path')
const here=path.resolve(__dirname,'../../content/角色设计')
const output=path.resolve(here,'../../game/battle/potential')
// Every generated actor inherits the same rule library. A later helper
// overriding an earlier one would silently change unrelated actors.
const handlers=new Map()
for (const file of ['context','targets','effects','mechanics','crew','squad','path','reserve']) {
  for (const [,name] of fs.readFileSync(path.join(output,file+'.gd'),'utf8').matchAll(/^(?:static )?func (\w+)\(/gm)) {
    if(handlers.has(name)) throw Error('重名潜能处理函数 '+name+' ('+handlers.get(name)+', '+file+')')
    handlers.set(name,file)
  }
}
const stages=['deploy','reserve','offer','touch','body','shot','volley','aim','deal','hit','kill','incoming','hurt','dodge','block','death','lethal','leave','cast','finish','heal','cure','aura','tick','round','spawn','broken','pet','contactPet','petHurt','petDie','device','blast','timer','fever','push','sp','dash','paddle','element','burst','status','shield','focus','cost','escape','retarget','rejoin','switch','resource','return','pulse','next','critical','targeted','castReady','exec','supply','gadget','movement','move','deployCost','deathPrep','exit']
const prefix={'':'same','*':'','+':'not same','=':'teammate()'}
const rowcode=fs.readFileSync(path.join(here,'潜能行动.tsv'),'utf8').replace(/^\uFEFF/,'').trim().split(/\r?\n/).slice(1)
// 2026-12 复核。仅使用地区、组织和小队字段。阿米娅职业形态共享身份。
// https://github.com/Kengxxiao/ArknightsGameData/blob/master/zh_CN/gamedata/excel/character_table.json
// https://prts.wiki/w/干员数据更改一览
const groupsById=Object.fromEntries(fs.readFileSync(path.join(here,'阵营归属.tsv'),'utf8').trimEnd().split(/\r?\n/).slice(1).map(row=>{
 const [id,name,...values]=row.split('\t')
 return [id,values.filter(Boolean)]
}))
let cards=JSON.parse(fs.readFileSync(path.resolve(output,'../../assets/roster.json'),'utf8'))
if (Object.keys(groupsById).length!==473 || cards.some(o=>!groupsById[o.id])) throw Error("阵营身份校验失败")
save(path.join(output,'factions.gd'),'extends RefCounted\nconst MEMBERSHIP := '+JSON.stringify(groupsById,null,'\t')+'\n\nstatic func matches(member: Dictionary, code: String) -> bool:\n\treturn code in MEMBERSHIP.get(member.get("id",""),[])\n')
// 阻挡数按各自最高阶段的基础值，阿米娅的两个额外职业使用 char_patch_table.json
const block=Object.fromEntries(fs.readFileSync(path.join(here,'接敌容量.tsv'),'utf8').trimEnd().split(/\r?\n/).slice(1).map(row=>{
 let [id,name,n]=row.split('\t')
 if(!Number.isInteger(+n)||+n<0||+n>9)throw Error('容量 '+id)
 return [id,Number(n)]
}))
if(cards.some(o=>block[o.id]===undefined))throw Error("接敌容量缺条")
save(path.join(output,'capacity.gd'),'extends RefCounted\nconst BASE := '+JSON.stringify(block,null,'\t')+'\n\nstatic func count(unit: Dictionary) -> int:\n\treturn int(unit.get("capacity",BASE.get(unit.get("id",""),1)))\n')
const groupSize=16,groups=[],map={},clauses=[]
const q=JSON.stringify
const grammar=/^([+*=]?)([a-zA-Z]+)(?:\s+((?:[^":]|"[^"]*")*?))?\s*:\s*(.+)$/
let total=0
for(let r of rowcode){
 const [seq,id,label,...def]=r.split('\t')
 let i=Number(seq),card=cards.find(op=>op.id===id)
 if(!card||card.name!==label||def.length!==6||map[id])throw Error(r)
 let no=Math.floor(i/groupSize)
 let source={}
 for(let j=0;j<3;j++){
  let tier=j+2,title=def[j*2],expr=def[j*2+1]
  if(!expr||card.duplicates[j].title!==title)throw Error(id+' #'+j)
  total++
  let c=0
  for(let piece of expr.split(';')){
   let match=piece.trim().match(grammar)
   if(!match||!stages.includes(match[2]))throw Error('parse '+label+' '+piece)
   let [,scope,evt,guard,actions]=match
   let quiet=actions.startsWith('~')
   if(quiet)actions=actions.slice(1)
   let cid=i*1000+tier*100+c++
   let condition=[prefix[scope],guard?'('+guard+')':''].filter(Boolean).join(' and ')
   let lines=['if rank>='+tier+':','\ttier = '+tier,'\tclause = '+cid]
   let spaces='\t'
   if(condition){lines.push('\tif '+condition+':'); spaces+='\t'}
   lines.push(spaces+'if evidence: old_state = state_digest()')
   for(let op of actions.split('&')){
    if(!op.trim())throw Error(label+' action '+actions)
    lines.push(spaces+op.trim())
   }
   lines.push(spaces+'fired('+(quiet?'true':'')+')')
   ;(source[evt]??=[]).push('# '+title,...lines)
   clauses.push([i,id,tier,cid,scope+evt,guard||'',actions].join('\t'))
  }
 }
 ;(groups[no]??=[]).push({i,id,label,source})
 map[id]=[no,i,Object.keys(source)]
}
if(!process.argv.includes('--partial')&&total!==1419)throw Error('expected 1419: '+total)
fs.mkdirSync(path.join(output,'rules'),{recursive:true})
let files=[]
for(let [j,group] of groups.entries()){
 if(!group){files.push('null');continue}
 let filename='rules/crew_'+String(j).padStart(2,'0')+'.gd'
 let lines=['extends "res://battle/potential/reserve.gd"','## 由潜能行动.tsv 编译。请修改行动表后重建。','','func run(key: String) -> void:','\tmatch index:']
 for(let {i,id,label,source} of group)lines.push('\t\t'+i+': _'+id+'(key)')
 for(let {i,id,label,source} of group){
  lines.push('','','# '+label,'func _'+id+'(key: String) -> void:','\tmatch key:')
  for(let [evt,content] of Object.entries(source))lines.push('\t\t'+q(evt)+':',...content.map(v=>'\t\t\t'+v))
 }
 save(path.join(output,filename),lines.join('\n')+'\n')
 files.push('preload("res://battle/potential/'+filename+'")')
}
let lib='extends RefCounted\nconst GROUPS := [\n\t'+files.join(',\n\t')+'\n]\nconst ACTORS := {\n'+Object.entries(map).map(([id,points])=>'\t'+q(id)+': '+q(points)+',').join('\n')+'\n}\n'
save(path.join(output,'library.gd'),lib)
save(path.join(here,'潜能判定.tsv'),'序号\t编号\t份数\t触发标识\t事件\t条件\t动作\n'+clauses.join('\n')+'\n')
console.log(Object.keys(map).length+' operators · '+total+' passives · '+clauses.length+' event handlers')
function save(file,s){if(!fs.existsSync(file)||fs.readFileSync(file,'utf8')!==s)fs.writeFileSync(file,s)}
