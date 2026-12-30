'use strict'
const path=require('path'),fs=require('fs'),assert=require('node:assert/strict')
const {choices}=require('./storyboards')
const {collect,root}=require('./catalog')
const {build}=require('./build')
const names={
 cut:'挥斩',claw:'爪击',ice:'冰刃',wolf:'狼影突袭',cross:'交错双斩',lash:'鞭击',pierce:'穿刺',beam:'贯通束',shot:'精确射击',jet:'喷流',crush:'砸地',shock:'震荡',blast:'爆裂',chain:'钩索牵引',link:'连携',arc:'电弧',ward:'护壁',signal:'号令',bloom:'群体回复',mend:'治疗',song:'声波',meteor:'落星',rain:'落雨',summon:'召回',hex:'削弱',vortex:'涡旋',field:'场域',burst:'引爆',bolt:'蓄力弹',volley:'齐射',blastwave:'冲击波',trap:'布设'
}
const source=collect()
const args=process.argv.slice(2)
const filter=args.filter(a=>!a.startsWith('--'))
let built=0,problems=[]
for(let m of source){
 let art=choices[m.name]
 if(!art)continue
 let folder=path.join(root,m.dir)
 if(filter.length&&!filter.includes(m.name)&&!filter.includes(m.id))continue
 if(!args.includes('--force')&&fs.existsSync(path.join(folder,'large.json')))continue
 assert.equal(art.id,m.id)
 try{
  for(let size of [1,2])build(m,size,folder)
  built++
  if(built%10===0)console.log(built,m.name)
 }catch(err){console.error(m.name,String(err.stack).split('\n').slice(0,4).join(' '));problems.push(m.name)}
}
if(args.includes('--cues')){
 let file=path.join(__dirname,'../../content/角色设计/cues.json'),cues=JSON.parse(fs.readFileSync(file))
 for(let m of source){
   let a=choices[m.name];if(!a)continue
   assert(names[a.style],a.style)
   cues[m.name]=m.skill+' · '+names[a.style]+'。'+(m.sustained?'出手后转入持续段，按战场判定收势。':'在出手帧触发，命中层独立播放。')
 }
 fs.writeFileSync(file,JSON.stringify(cues,null,2)+'\n')
}
console.log('built',built,'errors',problems.length,problems)
if(problems.length)process.exitCode=1
