'use strict'
// Node.js 22+。默认比对，只有 --apply 会更新已有的试玩 PNG。帧序或名单变化须先在游戏工程中确认。
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const { crc32 } = require('node:zlib')
const { randomUUID } = require('node:crypto')

const args = process.argv.slice(2)
assert(args.length === 0 || (args.length === 1 && args[0] === '--apply'), '用法：node 同步试玩素材.js [--apply]')
const apply = args.length === 1
const root = fs.realpathSync.native(path.resolve(__dirname, '../..'))
const changes = [], targets = new Set()

// 只使用已有普通文件，拒绝路径穿越、目录联接、符号链接和目标硬链接。
function file(rel, target = false) {
  const name = path.resolve(root, rel)
  assert(name.startsWith(root + path.sep) && fs.realpathSync.native(name) === name, '路径越界或重定向 ' + name)
  const stat = fs.lstatSync(name)
  assert(stat.isFile() && (!target || stat.nlink === 1), '文件类型或硬链接异常 ' + name)
  return name
}
const read = rel => fs.readFileSync(file(rel), 'utf8').replace(/^\uFEFF/, '')
const json = rel => JSON.parse(read(rel))
const sum = ms => ms.reduce((a,b) => a+b, 0)

function plan(source, rel, w, h) {
  const to = file('game/' + rel, true), data = fs.readFileSync(file('content/角色素材/' + source))
  assert(!targets.has(to), '重复目标 ' + rel)
  targets.add(to)
  assert(data.subarray(0,16).toString('hex') === '89504e470d0a1a0a0000000d49484452' &&
    data.readUInt32BE(16) === w && data.readUInt32BE(20) === h && data.readUInt16BE(24) === 0x0806,
    source + ' 应为 ' + w + ' × ' + h + ' RGBA PNG')
  let pos = 8, image = false
  while (pos < data.length) {
    const end = pos + 8 + data.readUInt32BE(pos)
    const tag = data.toString('ascii', pos+4, pos+8)
    assert(end+4 <= data.length && crc32(data.subarray(pos+4,end)) === data.readUInt32BE(end), source + ' PNG 校验失败')
    if (tag === 'IDAT') image = true
    pos = end + 4
    if (tag === 'IEND') break
  }
  assert(image && pos === data.length && data.toString('ascii',pos-8,pos-4) === 'IEND', source + ' PNG 结构异常')
  const prior = fs.readFileSync(to)
  if (!data.equals(prior)) changes.push({rel, to, data, prior})
}

function checkClips(meta, actor, runtime) {
  const {id, name} = actor
  assert(meta.id === id && meta.name === name && meta.columns === 8, name + ' 弹珠人索引不匹配')
  assert.deepEqual(meta.frameSize, [31,32], name + ' 单帧尺寸')
  assert.deepEqual(meta.clips, actor.sets.small, name + ' 动作索引与 small.json 不一致')
  let n = 0
  for (const clip of meta.clips) {
    assert(clip.start === n && clip.count === clip.ms.length && clip.ms.every(t => Number.isInteger(t) && t > 0), name + ' 帧序异常')
    n += clip.count
  }
  assert.equal(n, meta.count, name + ' 帧数异常')
  for (const move of ['idle','walk','attack','skill','hold','tired']) {
    const expected = runtime[move]
    for (const side of ['front','back']) {
      const key = side + '_' + move
      const clip = meta.clips.find(c => c.key === key)
      if (!expected && !clip && move !== 'skill') continue
      assert(clip && expected && clip.start === expected[side] && sum(clip.ms) === expected.length, name + ' ' + key + ' 与试玩帧序不匹配')
      assert.deepEqual(clip.ms, expected.ms, name + ' ' + key + ' 帧长')
      if (move === 'skill') assert.equal(clip.events.find(e => e.event === 'release')?.ms, runtime.release, name + ' 出手时点')
    }
  }
}

const library = json('content/角色素材/index.json')
const roster = json('game/assets/roster.json')
const clips = json('game/battle/native/skill_pose/clips.json')
const banners = roster.filter(o => o.cutin==='res://battle/native/cast_banner/'+o.id+'.png').map(o=>o.id)
assert.deepEqual(roster.map(o => o.id).sort(), Object.keys(clips).sort(), '试玩名单与技能帧序不一致')
assert.deepEqual(roster.map(o=>o.id),banners,'干员与切入立绘名单不一致')
for (const {id, name, sprite, portrait, kit} of roster) {
  const matches = library.filter(a => a.id === id)
  assert(/^char_\d+_\w+$/.test(id) && matches.length === 1, name + ' ID 缺失或重复')
  const actor = matches[0], dir = actor.dir
  assert(actor.name === name && actor.sets?.small && !/[\\/:]/.test(dir) && dir !== '.' && dir !== '..', name + ' 素材目录或动作异常')
  const base = 'assets/actors/' + id
  assert(sprite === 'res://' + base + '/idle.png' && portrait === 'res://' + base + '/portrait.png', name + ' 工程内角色路径变化')
  const {small,large,cutin} = actor.files
  for(const src of [small.timeline,small.actor,small.effects,small.front,large.timeline,large.actor,large.front,cutin]){
    assert(path.posix.dirname(src)===dir && !src.includes('\\'),name+' 索引文件路径不符')
  }
  const meta = json('content/角色素材/' + small.timeline)
  const fine = json('content/角色素材/' + large.timeline)
  assert.deepEqual(fine.clips,actor.sets.large,name+' 细绘动作索引')
  const idle = fine.clips.find(c=>c.key==='front_idle')
  assert(fine.id===id && idle.start===clips[id].idle.front && idle.loop,name+' 细绘待机帧序')
  assert.deepEqual(idle.ms,clips[id].idle.ms,name+' 细绘待机帧长')
  checkClips(meta, actor, clips[id])
  plan(small.front, base + '/idle.png', 15, 16)
  plan(large.front, base + '/portrait.png', 31, 32)
  plan(large.actor, base + '/large.png', 504,64*Math.ceil(fine.count/8))
  plan(small.actor, 'battle/native/skill_pose/' + id + '.png', 248, 32*Math.ceil(meta.count/8))
  plan(small.effects, 'battle/native/skill_pose/' + id + '_fx.png', 896, 96*Math.ceil(meta.count/8))
  if (banners.includes(id)) plan(cutin, 'battle/native/cast_banner/' + id + '.png', kit?768:1536, kit?512:1024)
}

// 先完成整个名单的预检，再按文件替换。临时文件同目录，原图在写完前保持可用。
for (const {rel,to,data,prior} of changes) {
  console.log((apply ? '更新 ' : '差异 ') + rel)
  if (!apply) continue
  const temp = to + '.' + randomUUID() + '.tmp'
  fs.writeFileSync(temp, data, {flag:'wx'})
  try {
    assert(prior.equals(fs.readFileSync(file('game/' + rel, true))), '预检后文件已改变 ' + rel)
    fs.renameSync(temp, to)
    assert(data.equals(fs.readFileSync(to)), '写入校验失败 ' + rel)
  } finally {
    if (fs.existsSync(temp)) fs.unlinkSync(temp)
  }
}
console.log(`校验 ${roster.length} 人、${banners.length} 张切入立绘，共 ${targets.size} 个文件，${apply ? '已更新' : '差异'} ${changes.length} 个。`)
if (!apply && changes.length) process.exitCode = 1
