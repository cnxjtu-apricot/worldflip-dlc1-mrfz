'use strict';

// 坐标是弹珠人原始像素。每个落点只画一个受击者，独立的 hit 层可以
// 按实际人数复用。持续姿态不主动产生受击闪；瞄准、飞行和落点可分别剪取。
const ICE = {d:'#37657d', m:'#6499ac', b:'#acdae2', w:'#fbffff'};
const ARC = {d:'#483f7e', m:'#716cc6', b:'#adaeff', w:'#f4faff'};
const GOLD = {d:'#84502e', m:'#bc7935', b:'#efb660', w:'#fff3bc'};
const BOLT = {d:'#5e4936', m:'#bd8445', b:'#efbc72', w:'#fff0bd'};
const IRIS = {d:'#533b80', m:'#8a65ae', b:'#d5a8ec', w:'#ffebff'};
const AQUA = {d:'#225c83', m:'#229cc3', b:'#74d9e5', w:'#e9ffff'};
const AMBER = {d:'#6a3d68', m:'#a36484', b:'#edac79', w:'#fff1b7'};
const MINT = {d:'#37645b', m:'#4e9980', b:'#94dbb2', w:'#f1ffdf'};

// 手绘点阵。每个图案以自身笔触起落安排高光，不预先烘焙抗锯齿。
const CHIP = ['..bw','dbb.','dm..'];
const MOTE = ['.b.','bwb','.m.'];
const FROST = ['....w','..bbw','.mbb.','dmm..','dm...'];
const FLETCH = ['bm..............','dbb.........bm..','.dmmmmmmmbbbwww.','dbb.........bm..','m...............'];
const RIBBON = ['..bb....','.dwwb...','...bwb..','mm..bwd.','.bmbbbm.','..dwmd..','..bwd...','.bm.....'];
const PETAL = ['..bw.','.bwwb','dmwb.','.db..'];
const BEAD = ['..bb..','.bmwb.','dbwwmb','.dmbb.','..dm..'];
const DROP = ['..b','.bw','bmw','.mb'];
const FOAM = ['...bb..','.bbwwb.','bwwwwwb','.bmmbb.'];
const SHARD = ['...w.','..bwb','.bbm.','dm...'];
const CRYSTAL = ['...b...','..mwb..','.mbwwb.','dbbwwbm','.mbbmd.','..mmd..','...d...'];
const VAPOR = ['..bb....','.bwwbb..','mbwwwwb.','.bmbbwwb','..dmmmb.'];

function mark(layer, x, y, pattern, palette) {
  layer.stamp(Math.round(x), Math.round(y), pattern, palette);
}

function stroke(layer, points, color, width = 1) {
  for (let i = 1; i < points.length; i++) {
    layer.line(...points[i - 1], ...points[i], color, width);
  }
}

function moved(points, x, y) {
  return points.map(([px, py]) => [x + px, y + py]);
}

function path(layer, x, y, points, color, width = 1) {
  stroke(layer, moved(points, x, y), color, width);
}

function patch(layer, x, y, points, color) {
  layer.poly(moved(points, x, y), color);
}

function points(layer, x, y, offsets, color) {
  for (const [ox, oy] of offsets) layer.px(x + ox, y + oy, color);
}

function glint(layer, x, y, palette, strong) {
  layer.px(x - 1, y, palette.b);
  layer.px(x, y, palette.w);
  layer.px(x, y - 1, palette.b);
  if (strong) {
    layer.px(x + 1, y, palette.b);
    layer.px(x, y + 1, palette.m);
  }
}

function body(c) { return [7 + (c.launch?.dx ?? c.dx), 8 + (c.launch?.dy ?? c.dy)]; }

// 将内、外两排轮廓接成非等宽笔锋。曲折的内缘表现扫过的空气及碎霜，
// 暗面、刃面、亮缘分别占不同宽度，轮廓不会退化成一条描边圆弧。
function scythe(layer, x, y, angles, radii, widths, color) {
  const polar = (degrees, radius) => {
    const a = degrees * Math.PI / 180;
    return [x + Math.cos(a) * radius, y + Math.sin(a) * radius];
  };
  const outer = angles.map((a, i) => polar(a, radii[i]));
  const inner = angles.map((a, i) => polar(a, radii[i] - widths[i])).reverse();
  layer.poly(outer.concat(inner), color);
}

function silver(c) {
  const [x,y] = body(c);
  const [tx,ty] = c.tip;
  const {move,f,under,flash,trail,hit} = c;
  if (move === 'ready' || move === 'hold') {
    glint(flash,tx,ty,ICE,f === 1);
    if (move === 'hold') {
      mark(under,x-3+f,y-6-f,CHIP,ICE);
      flash.px(tx-2,ty+1,ICE.m);
    }
    return {};
  }
  if (move === 'attack') {
    if (f === 1 || f === 2) glint(flash,tx,ty,ICE,f === 2);
    if (f === 3 || f === 4) {
      const shift = f-3;
      scythe(trail,x,y,[-48,-25,0,23,46],[11,15,16,14,9].map(r=>r+shift),[0,2,3,1,0],ICE.b);
      path(trail,x,y,[[11,-7],[14,-3],[15,1]],ICE.w);
      mark(hit,x+14+shift,y-2-shift,CHIP,ICE);
      return {impact:[x+15,y]};
    }
    if (f === 5) points(hit,x+15,y,[[2,-3],[3,1],[-1,3]],ICE.m);
    return {};
  }
  if (move !== 'skill') return {};
  if (f <= 2) {
    if (f > 0) {
      path(flash,tx,ty,[[-3,2],[-1,1],[1,-1],[3,-2]],ICE.b);
      glint(flash,tx+f-1,ty-1,ICE,true);
      mark(under,tx-7,ty-1-f,CHIP,ICE);
    }
    return {};
  }
  const angles = [-50,-39,-26,-12,3,18,33,44,50];
  if (f <= 5) {
    const radius = [28,46,48][f-3];
    const outer = [radius-6,radius-2,radius,radius-1,radius,radius-2,radius-4,radius-7,radius-10];
    const widths = f === 5 ? [0,1,3,3,2,2,1,1,0] : [0,3,6,7,7,5,4,2,0];
    scythe(under,x,y,angles,outer.map(r=>r-4),widths.map(w=>w+1),'#3c6e865f');
    scythe(trail,x,y,angles,outer,widths,ICE.m);
    scythe(trail,x,y,angles,outer,widths.map(w=>w*0.5),ICE.b);
    scythe(trail,x,y,[-39,-26,-12,3,18],outer.slice(1,6),[0,1,2,2,0],ICE.w);
    scythe(trail,x,y,[-47,-34,-16,5,16],[radius-9,radius-11,radius-9,radius-13,radius-17],[0,2,2,1,0],ICE.b);
    if (f === 3) path(flash,tx,ty,[[-3,2],[1,0],[5,-1],[9,-4]],ICE.w,2);
  }
  if (f >= 4) {
    const xh = x+37, yh = y-8, age = f-4;
    if (age < 2) {
      mark(hit,xh-1+age,yh-4-age,FROST,ICE);
      path(hit,xh,yh,[[-4,2],[-1,1],[2,-1],[7,-4]],ICE.w);
    } else {
      mark(hit,xh+age,yh-4-age,CHIP,ICE);
    }
    points(trail,x,y,[[30+age,-21-age],[39+age,9+age],[22+age,19+age]],age < 2 ? ICE.b : '#6190a281');
    return {impact:[xh,yh]};
  }
  return {};
}

// 盾前电弧有一个左右连续的主干，细枝永远折回长二格、宽一格的走廊。
function liskarm(c) {
  const [x,y] = body(c), [tx,ty] = c.tip;
  const {move,f,under,flash,trail,hit} = c;
  if (move === 'tired') {
    if (f < 2) {
      path(flash,tx,ty,[[0,0],[1,2],[-1,3],[0,4+f]],f ? ARC.m : ARC.b);
      under.px(tx-2,ty+3+f,ARC.m);
    }
    return {};
  }
  if (move === 'hold' || move === 'ready' || (f > 0 && f <= 2)) {
    if (move === 'attack') {
      if (f === 2) glint(flash,tx,ty,BOLT,false);
    } else {
      const h = (f % 2) ? -1 : 1;
      path(flash,tx,ty,[[-3,3],[-2,0],[-3,-1],[-1,-3],[0,h],[2,0]],ARC.b);
      glint(flash,tx,ty,ARC,f % 2 === 1);
    }
    return {};
  }
  if (move === 'attack') {
    if (f === 3) {
      patch(flash,tx,ty,[[0,-2],[2,-1],[6,-2],[3,0],[5,1],[1,2]],BOLT.b);
      path(trail,tx,ty,[[6,0],[9,-1],[12,-1]],BOLT.w);
    }
    if (f >= 4) {
      mark(hit,tx+11+(f-4),ty-2-(f-4),CHIP,BOLT);
      return {impact:[tx+12,ty-1]};
    }
    return {};
  }
  if (move !== 'skill' || f < 3) return {};
  const end = x+32, mid = (tx+end)*0.5, phase = f-3;
  const cy = Math.max(y-2,Math.min(y+2,ty));
  if (phase <= 2) {
    // 不同电流帧共享首尾电极，中段错位，外层电晕比主芯早一帧散开。
    const wave = phase % 2 ? -1 : 1;
    const spine = [[tx,cy],[tx+3,cy-2*wave],[mid-2,cy+wave],[mid+1,cy-2*wave],[mid,cy+2*wave],[end-5,cy-wave],[end,cy]];
    stroke(under,spine,'#6655be78',4);
    stroke(trail,spine,ARC.m,3);
    stroke(trail,spine,ARC.w);
    path(trail,mid,cy,[[0,0],[2,-3*wave],[1,-5*wave],[5,-4*wave],[8,-6*wave]],ARC.b);
    path(trail,end-9,cy,[[0,0],[2,2*wave],[1,4*wave],[4,3*wave],[6,5*wave]],ARC.b);
    glint(flash,tx,cy,ARC,true);
  }
  if (phase >= 1) {
    if (phase <= 2) {
      path(hit,end,cy,[[-2,3],[0,1],[2,2],[1,-1],[4,-3]],ARC.w,2);
      glint(hit,end+1,cy,ARC,true);
    } else {
      points(hit,end,cy,[[phase,-3-phase],[-phase-1,2],[2,phase]],phase===3?ARC.b:ARC.m);
    }
    return {impact:[end,cy]};
  }
  return {};
}

function fang(c) {
  const [x,y] = body(c), [tx,ty] = c.tip;
  const {move,f,under,flash,trail,hit} = c;
  if (move === 'hold' || move === 'ready') {
    // 无人等候时只有一份预存的号令；用同一枚翻动绶带表示，避免像叠层。
    mark(flash,x-7,y-8+(f%3===2?1:0),RIBBON,GOLD);
    if (f === 1) glint(under,x-4,y-7,GOLD,false);
    return {};
  }
  if (move === 'attack') {
    if (f === 2) glint(flash,tx,ty,GOLD,false);
    if (f === 3) {
      patch(trail,tx,ty,[[-4,2],[0,-1],[5,-2],[10,-1],[3,1],[0,2]],'#bec8bf');
      path(trail,tx,ty,[[0,0],[4,-1],[10,-1]],'#f6eac6');
      path(under,tx,ty,[[-6,3],[-1,2],[2,2]],'#a9805a8b');
    }
    if (f >= 4) {
      const age = f-4;
      mark(hit,tx+8+age,ty-3-age,CHIP,GOLD);
      points(hit,tx+9,ty,[[2+age,2+age],[-2,-2]],GOLD.b);
      return {impact:[tx+9,ty-1]};
    }
    return {};
  }
  if (move !== 'skill') return {};
  // 号令从枪尖升起，再顺着弯曲的授令路线抵达友方。终点是头像叠加锚，
  // 没有突刺、冲击波或敌方命中。每次指令只画一条路线。
  const dest = [x+35,y-11];
  if (f === 1 || f === 2) {
    mark(flash,tx-2,ty-5,RIBBON,GOLD);
    if (f === 2) glint(flash,tx+1,ty-7,GOLD,true);
  }
  if (f >= 3 && f <= 5) {
    const courier = [[tx+2,ty-4],[x+17,y-16],[x+28,y-15]][f-3];
    path(under,...courier,[[-7,2],[-4,1],[-2,2],[0,0]],'#ad813883');
    mark(trail,courier[0]-3,courier[1]-2,RIBBON,GOLD);
    points(trail,...courier,[[-5,3],[-8,4]],GOLD.b);
  }
  if (f >= 5) {
    const [hx,hy] = dest;
    if (f === 5) glint(hit,hx,hy,GOLD,true);
    if (f === 6) {
      mark(hit,hx-2,hy-4,RIBBON,GOLD);
      path(hit,hx,hy,[[-5,-2],[-4,1],[-2,3],[0,3]],GOLD.m);
    }
    if (f === 7) points(hit,hx,hy,[[-4,-4],[3,-5],[5,-2]],GOLD.b);
    return {impact:dest};
  }
  return {};
}

function arrowFlight(c, age, tx, ty, second) {
  const {under,flash,trail,hit} = c;
  if(c.launch) [tx,ty] = second ? c.launch2.tip : c.launch.tip;
  const y = ty + (second ? 1 : 0);
  const ranges = [4,18,31];
  if (age === 0) {
    patch(flash,tx,y,[[-2,-2],[1,-1],[4,-2],[2,0],[4,2],[0,1],[-2,2]],BOLT.b);
    flash.px(tx+2,y,BOLT.w);
  }
  if (age >= 0 && age <= 2) {
    const front = tx+ranges[age];
    // 首帧箭头刚离弦；箭尾不可穿过弩身。下一格才展开完整尾羽。
    if (age === 0) {
      path(trail,tx,y,[[0,0],[4,0]],BOLT.w);
      trail.px(tx+2,y-1,BOLT.m);
    } else {
      mark(trail,front-14,y-2,FLETCH,BOLT);
      path(under,front,y,[[-21,1],[-17,1],[-14,0]],'#bfa87a79');
    }
  }
  if (age === 2 || age === 3) {
    const hx = tx+31, hy = y;
    if (age === 2) {
      path(hit,hx,hy,[[-4,2],[-1,0],[1,0],[3,-2]],BOLT.w);
      mark(hit,hx,hy-4,CHIP,BOLT);
    } else {
      points(hit,hx,hy,[[2,-4],[5,-2],[1,3]],BOLT.m);
    }
    return {impact:[hx,hy]};
  }
  return {};
}

function kroos(c) {
  const [tx,ty] = c.tip;
  const {move,f,flash} = c;
  if (move === 'ready' || move === 'hold' || (f < 3 && (move === 'skill' || f === 2))) {
    const color = f % 2 ? BOLT.w : BOLT.b;
    path(flash,tx,ty,[[-4,-3],[-3,-2],[-2,0],[-3,1],[-4,2]],color);
    if (move !== 'attack') flash.px(tx-5,ty,BOLT.m);
    return {};
  }
  if (move !== 'attack' && move !== 'skill') return {};
  const first = arrowFlight(c,f-3,tx,ty,false);
  if (move === 'skill' && f >= 5) {
    const second = arrowFlight(c,f-5,tx,ty,true);
    return second.impact ? second : first;
  }
  return first;
}

function orchid(c) {
  const [x,y] = body(c), [tx,ty] = c.tip;
  const {move,f,under,flash,trail,hit} = c;
  const active = move === 'skill';
  if (move === 'ready' || move === 'hold' || (f > 0 && f < 3)) {
    const s = f % 3;
    mark(flash,tx-2,ty-3,PETAL,IRIS);
    points(flash,tx,ty,[[-3-s,1],[2+s,-2],[0,-4-s]],IRIS.b);
    if (move === 'hold' || active) path(under,tx,ty,[[-3,2],[-4,0],[-2,-3],[0,-3]],IRIS.m);
    return {};
  }
  if (move !== 'attack' && !active) return {};
  // 强化窗口强化咏唱节拍。单枚法弹的花瓣尖与其脚下停顿纹分属两层。
  const hx = x+30, hy = y;
  if (f >= 3 && f <= 4) {
    const px = f === 3 ? tx+4 : hx-2;
    const py = f === 3 ? ty : hy;
    mark(trail,px-2,py-2,BEAD,IRIS);
    patch(trail,px,py,[[-8,1],[-4,-1],[-2,0],[0,0],[-1,1],[-5,1]],IRIS.m);
    mark(trail,px-5,py-4,PETAL,IRIS);
    trail.px(px-7,py+2,IRIS.b);
    if (f === 3) glint(flash,tx,ty,IRIS,true);
  }
  if (f >= 4) {
    const age = f-4;
    const w = [3,6,7,8][age];
    const color = age < 2 ? IRIS.b : '#9778ad94';
    path(hit,hx,hy+5,[[-w,-1],[-w+1,0],[-2,1],[1,2],[w-1,1],[w,-1]],color);
    path(hit,hx,hy+5,[[-w+2,-2],[-2,-3],[2,-3],[w-2,-2]],IRIS.m);
    if (age < 2) {
      mark(hit,hx+age,hy-3-age,PETAL,IRIS);
      hit.px(hx-2,hy,IRIS.w);
    }
    return {impact:[hx,hy]};
  }
  return {};
}

function shaw(c) {
  const [x,y] = body(c), [tx,ty] = c.tip;
  const {move,f,under,flash,trail,hit} = c;
  if (move === 'hold' || move === 'ready' || (f > 0 && f < 3)) {
    mark(flash,tx-1,ty-1,DROP,AQUA);
    if (f === 2 || move === 'ready') flash.px(tx+2,ty,AQUA.w);
    if (move === 'hold' && f === 3) mark(under,tx,ty+2,DROP,AQUA);
    return {};
  }
  if (move !== 'attack' && move !== 'skill') return {};
  const heavy = move === 'skill';
  const rim = x + (heavy ? 32 : 16);
  const hy = Math.max(y-2,Math.min(y+2,ty));
  if (f >= 3 && f <= (heavy ? 6 : 4)) {
    const end = f === 3 ? tx+(rim-tx)*0.62 : rim;
    const width = heavy ? (f === 6 ? 2 : 4) : 2;
    const mid = (end+tx)*0.5;
    const flick = (f%2 ? -1 : 1);
    under.poly([[tx,ty],[mid,hy+width],[end,hy+width+2],[end-3,hy+width+2],[mid-1,hy+width+1],[tx,ty+1]],'#287b9d68');
    trail.poly([[tx,ty-1],[mid-3,hy-width+1],[mid+1,hy-width],[end-3,hy-width+1],[end,hy-width-1],[end,hy+width],[mid+1,hy+width-1],[mid-3,hy+width],[tx,ty+1]],AQUA.m);
    stroke(trail,[[tx,ty],[mid-2,hy-1],[mid+1,hy+flick],[end-4,hy-2*flick],[end-1,hy-flick]],AQUA.b,2);
    stroke(trail,[[tx+2,ty],[mid-2,hy-1],[mid+1,hy]],AQUA.w);
    mark(flash,tx-1,ty-2,FOAM,AQUA);
    if (heavy && f >= 4) {
      mark(trail,mid+2,hy-width-1,FOAM,AQUA);
      points(trail,mid,hy,[[-3,-width-2],[0,width+2],[9,-width-1]],AQUA.b);
    }
  }
  if (f >= 4) {
    const age = f-4;
    if (age < 3) {
      const reach = heavy ? 4 : 2;
      path(hit,rim,hy,[[-1,0],[1,-1],[2,-2],[reach,-3-age],[reach+2,-3-age]],AQUA.b,2);
      path(hit,rim,hy,[[-1,1],[1,2],[2,4],[4,4+age]],AQUA.w);
      mark(hit,rim-2,hy-2,FOAM,AQUA);
    }
    if (age > 0) {
      mark(hit,rim+age,hy-5-age,DROP,AQUA);
      points(hit,rim,hy,[[age+3,-6+age],[-2-age,4+age],[3+age,4]],AQUA.b);
    }
    return {impact:[rim,hy]};
  }
  return {};
}

function durin(c) {
  const [x,y] = body(c), [tx,ty] = c.tip;
  const {move,f,under,flash,trail,hit} = c;
  const heavy = move === 'skill';
  if (move === 'ready' || move === 'hold' || (f > 0 && f <= 2)) {
    if (move === 'attack') {
      glint(flash,tx,ty,AMBER,f === 2);
    } else {
      // 满能仅让晶核在原位翻面，空场不把蓄能画成已经发射的弹。
      mark(flash,tx-3,ty-4,CRYSTAL,AMBER);
      const raised = f%2;
      path(under,tx,ty,[[-5,1],[-5,-1-raised],[-3,-3-raised]],AMBER.m);
      points(flash,tx,ty,[[4,-2-raised],[-2,4]],AMBER.b);
    }
    return {};
  }
  if (move !== 'attack' && !heavy) return {};
  const hx = x+40, hy = y-1;
  if (f === 3 || f === 4) {
    const px = f === 3 ? tx+6 : hx-4;
    const py = f === 3 ? ty : hy;
    patch(trail,px,py,[[-10,0],[-6,-2],[-4,-1],[-1,-2],[2,0],[-2,2],[-5,1]],AMBER.m);
    if (heavy) {
      mark(trail,px-3,py-3,CRYSTAL,AMBER);
      mark(under,px-9,py-3,SHARD,AMBER);
      path(trail,px,py,[[-6,3],[-3,4],[1,4],[4,2]],AMBER.b);
      points(trail,px,py,[[-11,-3],[-7,4],[3,-4]],AMBER.b);
    } else {
      mark(trail,px-1,py-2,BEAD,AMBER);
    }
    if (f === 3) glint(flash,tx,ty,AMBER,true);
  }
  if (f >= 4) {
    const age = f-4;
    if (age < 2) {
      mark(hit,hx-2,hy-2,heavy ? CRYSTAL : BEAD,AMBER);
      path(hit,hx,hy,[[-3,2],[-1,0],[2,-1],[4,-3]],AMBER.w);
    }
    if (heavy && age > 0) {
      mark(hit,hx+age*2,hy-3-age,SHARD,AMBER);
      mark(hit,hx-5-age,hy+age,CHIP,AMBER);
      points(hit,hx,hy,[[4+age,2+age],[-2,-4-age],[1,4+age]],age<3?AMBER.b:AMBER.m);
    } else if (age > 0) {
      points(hit,hx,hy,[[3,-2],[-1,2],[2,1]],AMBER.m);
    }
    return {impact:[hx,hy]};
  }
  return {};
}

function lancet(c) {
  const [x,y] = body(c), [tx,ty] = c.tip;
  const {move,f,under,flash,trail,hit} = c;
  const reinforced = move === 'skill';
  if (move === 'ready' || move === 'hold' || (f > 0 && f <= 2)) {
    glint(flash,tx,ty,MINT,f%2 === 1);
    if (reinforced || move === 'hold') {
      path(under,tx,ty,[[-2,2],[-2,0],[-1,-1],[1,-1]],MINT.m);
      flash.px(tx+2,ty-1,MINT.b);
    }
    return {};
  }
  if (move !== 'attack' && !reinforced) return {};
  // 普通和强化均只有一个受疗落点；不使用爆炸、贯穿线或敌人受击碎片。
  const hx = x+35, hy = y+1;
  if (f === 3 || f === 4 || (reinforced && f === 5)) {
    const end = f === 3 ? 0.45 : 1;
    const start = f === 5 ? 0.35 : 0;
    const ages = [0.08,0.30,0.53,0.74,0.91];
    for (let i = 0; i < ages.length; i++) {
      const t = ages[i] + (f === 3 ? -0.07 : 0);
      if (t < start || t > end) continue;
      const px = tx+(hx-tx)*t;
      const py = ty+(hy-ty)*t-3*Math.sin(t*Math.PI);
      const puff = reinforced && i%2 ? VAPOR : DROP;
      mark(trail,px-1,py-2,puff,MINT);
      if (reinforced) {
        points(under,px,py,[[-3,1],[-2,3],[3,-3]],'#79bc9d85');
      }
    }
    if (f === 3) mark(flash,tx-1,ty-2,VAPOR,MINT);
  }
  if (f >= 4) {
    const age = f-4;
    if (age < 2) {
      // 手绘向上包拢的雾瓣；外侧散点保留透明间隙，可叠在友方像上。
      path(hit,hx,hy,[[-4,-2],[-4,0],[-3,2],[-1,3],[2,2],[4,0],[4,-1]],MINT.b,1);
      if (reinforced) {
        mark(hit,hx-5,hy-3-age,VAPOR,MINT);
        mark(hit,hx,hy-2-age,DROP,MINT);
      }
      glint(hit,hx,hy-1,MINT,true);
    }
    if (age > 0) {
      const color = age === 3 ? '#6ba88d96' : MINT.b;
      points(hit,hx,hy,[[-4,-1-age],[-1,-3-age],[2,-2-age],[4,-age]],color);
      if (age === 2) mark(hit,hx-1,hy-5-age,MOTE,MINT);
    }
    return {impact:[hx,hy]};
  }
  return {};
}

const render = {
  '银灰': silver, '雷蛇': liskarm, '芬': fang, '克洛丝': kroos,
  '梓兰': orchid, '阿消': shaw, '杜林': durin, 'Lancet-2': lancet,
};

module.exports = function fx(context) {
  const draw = render[context.name];
  if (!draw || !['attack','skill','hold','ready','tired'].includes(context.move)) return {};
  if (context.move === 'tired' && context.name !== '雷蛇') return {};
  return draw(context);
};
