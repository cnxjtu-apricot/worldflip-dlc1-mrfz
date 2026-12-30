'use strict'
const fs=require('node:fs'),path=require('node:path')
const assert=require('node:assert/strict')
const root=path.resolve(__dirname,'../../content/角色素材')
const cards=JSON.parse(fs.readFileSync(path.resolve(__dirname,'../../content/角色设计/干员角色卡设计.json'),'utf8').replace(/^\uFEFF/, '')).cards
const cues=require('../../content/角色设计/cues.json')
const read=file=>JSON.parse(fs.readFileSync(file,'utf8'))
const byDir=new Map(cards.map(c=>[c.name+'_'+c.id.split('_')[1],c]))
assert.equal(byDir.size,cards.length,'duplicate character directory')
// Original CSV columns are quoted, including the escaped quotes in "Justice Knight".
function nativeInfo(){
 const data=fs.readFileSync(path.join(root,'干员索引.csv'),'utf8').trim().split(/\r?\n/)
 const header=data.shift().slice(1,-1).split('","')
 return new Map(data.map((line,i)=>{
  const cols=line.slice(1,-1).split('","').map(v=>v.replaceAll('""','"'))
  assert.equal(cols.length,header.length,'干员索引.csv 行 '+(i+2))
  const row=Object.fromEntries(header.map((key,j)=>[key,cols[j]]))
  return [row['角色ID'],{english:row['英文名'],originalMode:row['模式'],originalRole:row['职业'],originalOrder:i}]
 }))
}
function duration(active){
 if(active.window==='2秒烹饪＋5秒治疗')return 7
 const match=active.window.match(/(?:^|无人机|娃娃|剪击|睡眠|眠兽|电球|雷区|首轮|最多|单元|药区|俄耳甫斯|增益)([0-9.]+)秒/)
 if(match)return parseFloat(match[1])
 // Toggle, infinite and magazine windows carry a loop without a timer.
 return 0
}
function sustained(active){
 return duration(active)>0||/弹药|至退场|手动关闭|永续|耗尽|持续到|切换|收起|无限|每秒|常驻|持续至|关闭|秒|独立敌方命中|急救|提前引爆|段|独立突进|两轮喂养|增益计时|留存至/.test(active.window)
}
function collect(){
 const original=nativeInfo()
 const roster=[]
 for(const d of fs.readdirSync(root,{withFileTypes:true})){
  if(!d.isDirectory())continue
  const dir=d.name,card=byDir.get(dir)
  assert(card,'未能在角色卡找到 '+dir)
  const {name,id,stars,profession:role,branch,active,wiki,prts_number:number}=card
  const seconds=duration(active)
  roster.push({name,id,dir,...original.get(id),code:id.split('_')[1],number,stars:'零一二三四五六'[stars],role,branch,
    skill:wiki.source_skill.name,seconds,sustained:sustained(active),mode:active.activation,recovery:active.recovery,window:active.window,
    sourceSkill:active.name,borrowed:!!wiki.borrowed_skill_revision||active.name.startsWith('借用'),
    release:wiki.released,effect:active.effect,basic:card.basic,cue:cues[name]||'',
    source:wiki.revision,skillPage:wiki.borrowed_skill_revision||wiki.revision})
 }
 return roster.sort((a,b)=>(a.number??Infinity)-(b.number??Infinity)||Number(a.code)-Number(b.code))
}
function resolveEntry(card){
 const {dir,id}=card,folder=path.join(root,dir)
 const file=f=>{assert(fs.statSync(path.join(folder,f)).isFile(),dir+'/'+f);return dir+'/'+f}
 const files={},entry={...card,files,sets:null}
 const animated=['small.json','large.json','cutin.png'].some(f=>fs.existsSync(path.join(folder,f)))
 if(animated){entry.sets={};files.cutin=file('cutin.png')}
 for(const size of ['small','large']){
  const layer=files[size]={front:file('front_'+size+'.png'),source:file('front_'+size+'.aseprite')}
  if(!animated)continue
  layer.timeline=file(size+'.json')
  const data=read(path.join(root,layer.timeline))
  assert.equal(data.id,id);assert.equal(data.sheet,size)
  entry.sets[size]=data.clips
  for(const suffix of ['','_fx','_gear','_shadow','_under','_flash','_trail','_hit','_effects']){
   layer[suffix.slice(1)||'actor']=file(size+suffix+'.png')
  }
  layer.actorSource=file(size+'.aseprite')
  layer.fxSource=file(size+'_fx.aseprite')
  if(data.field){
   (entry.fields??={})[size]=data.field
   layer.field=file(size+'_field.png');layer.fieldSource=file(size+'_field.aseprite')
  }
 }
 return entry
}
function refresh(){
 const entries=collect().map(resolveEntry)
 assert(entries.length>0)
 const json=JSON.stringify(entries)
 fs.writeFileSync(path.join(root,'index.json'),JSON.stringify(entries,null,2)+'\n')
 fs.writeFileSync(path.join(root,'index.js'),'window.ART = '+json+';\n')
 console.log('已索引',entries.length,'个角色，其中',entries.filter(e=>e.sets).length,'人有动作')
 return entries
}
module.exports={collect,refresh,root}
if(require.main===module)refresh()
