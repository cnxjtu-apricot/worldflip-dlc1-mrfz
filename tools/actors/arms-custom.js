'use strict';

// Each pose is [weapon hand x, y, weapon tilt, second hand x, y] at the
// small sprite's native scale. Zero degrees points right, +90 points down.
// These are discrete keys, including separate recoil and catch poses.
const actors = {
  '银灰': {
    prop: 'blade', coat: '#545562', shade: '#282735', cuff: '#adb4bd', glove: '#35323d',
    poses: {
      rest: [9,12,-61,4,12], draw: [7,12,-134,4,10], lift: [8,9,-108,2,10],
      coil: [6,8,-155,2,9], slash: [12,10,-9,1,10], follow: [13,11,24,2,12],
      backcut: [11,9,-45,3,11], salute: [8,10,-92,4,11], tuck: [6,12,-155,5,12],
      jab: [12,11,-25,4,11], ear: [10,12,-60,3,6], mantle: [9,12,-63,2,9],
    },
    keys: {
      idle: 'rest rest mantle ear mantle rest', ready: 'draw lift',
      attack: 'rest draw lift jab backcut rest', skill: 'draw lift coil slash follow backcut tuck rest',
      hold: 'lift backcut slash backcut', deploy: 'tuck draw salute rest',
      victory: 'follow backcut salute tuck mantle rest',
    },
  },
  '雷蛇': {
    prop: 'shieldgun', coat: '#3d4972', shade: '#23253f', cuff: '#778caa', glove: '#34394a',
    poses: {
      rest: [10,12,53,3,12], brace: [9,11,17,5,10], sight: [11,10,-7,5,9],
      fire: [13,10,-1,5,9], kick: [11,9,-20,5,9], cover: [9,10,46,5,8],
      sag: [10,13,67,4,11], wave: [11,8,-67,4,10], hail: [10,7,-78,5,9],
    },
    keys: {
      idle: 'rest rest brace brace rest rest', ready: 'brace sight',
      attack: 'rest brace sight fire kick rest', skill: 'rest brace sight fire kick fire sag rest',
      hold: 'sight fire kick sight', tired: 'sag sag rest', deploy: 'sag cover brace rest',
      victory: 'rest cover wave hail wave rest',
    },
  },
  '芬': {
    prop: 'spear', coat: '#477091', shade: '#263345', cuff: '#79abe3', glove: '#f7d6bc',
    poses: {
      rest: [9,12,-66,4,12], low: [8,12,27,5,11], pull: [6,11,6,4,11],
      jab: [12,10,-4,9,10], recoil: [10,11,6,6,11], up: [9,9,-88,4,10],
      command: [12,8,-74,4,9], beckon: [12,8,-81,4,8], badge: [9,12,-65,7,10],
    },
    keys: {
      idle: 'rest rest badge badge badge rest', ready: 'low pull',
      attack: 'rest low pull jab recoil rest', skill: 'rest low pull command beckon up low rest',
      hold: 'up command beckon up', deploy: 'low up beckon rest',
      victory: 'low up command beckon up rest',
    },
  },
  '克洛丝': {
    prop: 'bow', coat: '#83a451', shade: '#384439', cuff: '#b4cc75', glove: '#f5ccb4',
    poses: {
      rest: [8,12,26,10,13], rise: [8,11,7,11,11], aim: [8,10,-3,11,10],
      draw: [7,10,-5,10,10], shot: [9,10,-2,12,10], kick: [7,9,-17,10,9],
      catch: [8,11,8,11,11], wave: [8,11,-36,3,8], greet: [8,12,-25,2,8],
    },
    keys: {
      idle: 'rest rest catch rest rest rest', ready: 'rise draw',
      attack: 'rest rise draw shot kick rest', skill: 'rest rise draw shot kick shot catch rest',
      hold: 'aim draw aim catch', deploy: 'rest wave greet rest',
      victory: 'rest rise wave greet wave rest',
    },
  },
  '梓兰': {
    prop: 'orchidStaff', coat: '#ecedf1', shade: '#454252', cuff: '#9c79b3', glove: '#ffdbc6',
    poses: {
      rest: [9,12,-66,4,12], cross: [7,11,-116,6,11], lift: [9,8,-76,5,10],
      poise: [10,9,-44,4,10], point: [12,10,-20,4,11], flick: [10,8,-53,3,10],
      dip: [10,12,12,4,12], scarf: [9,12,-66,6,9], brim: [9,12,-66,3,5],
    },
    keys: {
      idle: 'rest scarf scarf brim scarf rest', ready: 'cross lift',
      attack: 'rest cross poise point flick rest', skill: 'cross poise lift point flick point dip rest',
      hold: 'poise point flick point', deploy: 'rest brim scarf rest',
      victory: 'rest brim brim scarf scarf rest',
    },
  },
  '阿消': {
    prop: 'nozzle', coat: '#55505b', shade: '#272834', cuff: '#ffe347', glove: '#6b564a',
    poses: {
      rest: [8,12,23,10,13], grasp: [7,12,20,9,12], prime: [7,11,-8,10,10],
      push: [10,10,-3,13,10], recoil: [7,10,-15,10,9], resist: [8,11,-4,11,11],
      vent: [9,12,34,11,13], radio: [8,12,22,3,7], salute: [8,12,20,4,6],
    },
    keys: {
      idle: 'rest grasp radio radio grasp rest', ready: 'grasp prime',
      attack: 'rest grasp prime push resist rest', skill: 'grasp prime resist push recoil resist vent rest',
      hold: 'prime push recoil resist', deploy: 'grasp radio prime rest',
      victory: 'rest radio salute salute radio rest',
    },
  },
  '杜林': {
    prop: 'durinStaff', coat: '#414159', shade: '#221e33', cuff: '#6076a0', glove: '#ffe0c9',
    poses: {
      rest: [8,12,-54,3,12], drag: [7,13,20,4,13], cup: [8,11,-85,5,10],
      raise: [9,8,-85,5,9], gather: [8,9,-60,7,10], cast: [12,10,-16,7,11],
      flop: [9,12,27,3,13], rub: [8,12,-58,5,7], brim: [9,11,-65,3,5],
      wave: [10,8,-69,3,6],
    },
    keys: {
      idle: 'rest drag rub rub rub rest', ready: 'cup gather',
      attack: 'drag cup gather cast flop rest', skill: 'drag cup raise cast gather flop drag rest',
      hold: 'cup gather raise gather', deploy: 'drag cup wave rest',
      victory: 'rest brim wave wave brim rest',
    },
  },
  'Lancet-2': {
    prop: 'medUnit', coat: '#e8eddc', shade: '#333643', cuff: '#adb2ac', glove: '#d93541',
    poses: {
      rest: [10,7,3,7,6], survey: [10,7,-25,7,6], fold: [9,8,32,7,7],
      press: [9,8,12,7,7], aim: [11,7,-12,7,6], spray: [12,7,-10,7,7],
      hiss: [11,7,-17,7,6], high: [11,6,-34,7,6], nod: [10,8,25,7,7],
    },
    keys: {
      idle: 'rest rest survey survey aim rest', ready: 'press aim',
      attack: 'rest survey aim spray hiss rest', skill: 'rest press high spray hiss high fold rest',
      hold: 'high hiss spray high', deploy: 'fold press survey rest',
      victory: 'rest nod survey nod survey rest',
    },
  },
};

// A prop uses its own local pixel profile. The grip is (0, 0), +x runs
// towards its tip. Rotate the profile around the fist before rasterization.
function weaponPlane(layer, at, angle, s) {
  const rad = angle * Math.PI / 180;
  const cs = Math.cos(rad), sn = Math.sin(rad);
  const xy = ([u, v]) => at(u * cs - v * sn, u * sn + v * cs);
  return {
    tip: length => xy([length, 0]),
    poly: (points, col) => layer.poly(points.map(xy), col),
    edge: (a, b, col, w = 1) => layer.line(...xy(a), ...xy(b), col, Math.max(1, Math.round(w * s))),
    dot: (p, col) => layer.px(...xy(p), col),
  };
}

const ink = '#252632';
const steel = '#77889a';
const silver = '#d8e0df';

function blade(w, large) {
  w.poly([[-2,-.5],[.6,-.5],[1,-1.1],[5.2,-1],[7.9,-1.7],[7,0],[1,.65],[-2,.5]], ink);
  w.edge([1.1,-.45],[6.7,-.9], silver, .7);
  w.edge([.9,-1.5],[1.3,1.3], '#ceb777', .9);
  w.dot([-2,0], '#d5be80');
  if (large) w.edge([2,.08],[5.9,-.22], '#8e9ba7', .4);
  return w.tip(7.9);
}

function sidearm(w, large) {
  w.poly([[-1.6,-1.2],[3.5,-1.2],[4.3,-.6],[4.2,.35],[.8,.45],[-.2,1.8],[-1,1.4]], ink);
  w.edge([-.9,-.85],[3.5,-.85], '#72829e', .7);
  w.dot([3.7,-.55], '#a4e1f6');
  if (large) w.dot([1.55,-1.25], '#c7d8ee');
  return w.tip(4.2);
}

function spear(w, large) {
  w.edge([-4,0],[5.4,0], '#4f6e90', 1.05);
  if (large) w.edge([-3.8,-.2],[4.8,-.2], '#81909b', .45);
  w.poly([[4.3,0],[5.1,-1.1],[8.3,-.1],[5.2,1],[4.6,.35]], ink);
  w.edge([5,-.5],[7.9,-.1], silver, .65);
  w.edge([4.3,-.5],[4.3,.4], '#f8be5b',.8);
  w.edge([5.2,.24],[7.4,.1], '#88c6ee',.5);
  w.dot([-3.9,0], '#d4bf8a');
  return w.tip(8.3);
}

function crossbow(w, large, released) {
  w.poly([[-2.2,-.5],[-1,-.65],[1.6,-.45],[5.1,-.6],[5.5,.3],[1,.7],[-1.8,1.2]], ink);
  w.edge([-1.6,.45],[3.5,.15], '#9d7d56', .75);
  w.edge([.4,-.8],[4.4,-.8], '#d3c8a2', .5);
  // Tips are swept back. A drawn string forms a much deeper V; on loosing
  // it jumps forwards independently of the stock and both bow limbs.
  const nock = released ? 3.7 : .15;
  w.edge([2.1,-2.8],[nock,-.35], '#adae9e', .45);
  w.edge([nock,-.35],[2.2,2.45], '#adae9e', .45);
  w.edge([2.1,-2.8],[4.35,-.45], '#504a3e', .85);
  w.edge([4.35,-.45],[2.2,2.45], '#504a3e', .85);
  if (large) w.edge([2.4,-2.45],[4,-.75], '#c8b890', .45);
  return w.tip(5.5);
}

function orchidStaff(w, large) {
  w.edge([-4,0],[4.9,0], '#393342', .95);
  w.poly([[4.1,0],[5,-1.25],[6.5,-1.65],[7.4,-.6],[6.8,.9],[5.7,1.2]], '#544563');
  w.edge([5.05,-.7],[6.4,-1.25], '#cdb8dd', .65);
  w.dot([6.15,0], '#a894c7');
  w.dot([-4,0], '#c6b69a');
  if (large) w.edge([-.7,-.2],[3.2,-.2], '#ac9d99', .45);
  return w.tip(7.2);
}

function waterNozzle(w, large) {
  w.poly([[-2,-.6],[-.8,-1.1],[.7,-1.2],[1.45,-.7],[4,-.7],[4.6,-1.3],[5.75,-1],[5.75,1],[4.35,1.2],[3.8,.65],[.6,.9],[-1.3,1]], ink);
  w.edge([-1.3,-.5],[.7,-.5], '#cd6344', 1);
  w.edge([1,-.35],[4,-.35], '#93a1a8', .8);
  w.edge([5.1,-.8],[5.1,.7], '#d7c49b', .85);
  if (large) w.dot([.5,-1.25], '#ffe06d');
  return w.tip(5.75);
}

function durinStaff(w, large, charged) {
  w.edge([-3.25,0],[3.7,0], '#393346', .95);
  w.poly([[3.1,0],[3.9,-1.25],[5.35,-1.65],[6.3,0],[5.55,1.3],[4.2,1.4]], '#3f4260');
  w.edge([4.15,-.75],[5.35,-.85], '#9f9ac7', .65);
  w.dot([5.15,0], charged ? '#efeaff' : '#a4a7d2');
  if (large) w.dot([3.75,.85], '#d7c49a');
  return w.tip(6.3);
}

function medNozzle(w, large) {
  w.poly([[-1.4,-1.05],[.75,-1.4],[2,-1.1],[2.85,-.55],[4.25,-.55],[4.75,0],[4.2,.65],[2.35,.65],[1.2,1.1],[-1.3,.8]], '#3e4950');
  w.edge([-.75,-.55],[1.75,-.65], '#dae0d3', 1);
  w.dot([2.2,0], '#8dabb0');
  w.dot([4.1,0], '#9fe2db');
  if (large) w.dot([-.55,-.9], '#d04849');
  return w.tip(4.75);
}

// Short physical actions retain each carrier's particular weight and grip.
// Keeled-over poses keep the weapon close and below the line of the face.
const travel = {
  blade:       ['rest mantle rest draw', 'draw lift jab', 'mantle coil rest', 'rest mantle tuck tuck'],
  shieldgun:   ['rest brace rest sag', 'cover sight brace', 'brace cover sag', 'cover sag sag rest'],
  spear:       ['rest low rest up', 'pull jab recoil', 'low pull rest', 'rest recoil low low'],
  bow:         ['rest catch rest rise', 'rise aim kick', 'rise kick catch', 'rest catch rest rest'],
  orchidStaff: ['rest scarf rest dip', 'cross lift point', 'cross scarf dip', 'cross dip rest dip'],
  nozzle:      ['rest grasp rest resist', 'grasp push recoil', 'prime recoil resist', 'grasp vent vent rest'],
  durinStaff:  ['drag rest flop rest', 'cup cast flop', 'gather rub flop', 'rest flop drag drag'],
  medUnit:     ['rest press rest survey', 'fold high aim', 'aim fold hiss', 'rest nod fold fold'],
};
const travelIndex = {walk: 0, launch: 1, hurt: 2, down: 3};
const recovery = {
  blade: 'follow tuck rest', shieldgun: 'sag sag rest', spear: 'recoil low rest',
  bow: 'kick catch rest', orchidStaff: 'flick dip rest', nozzle: 'recoil vent rest',
  durinStaff: 'flop drag rest', medUnit: 'hiss fold rest',
};

// Whichever hand is towards the viewer is drawn last. Both hands end at
// the same drawing's grip coordinates on both the front and rear views.
function arm(layer, point, shoulder, wrist, p, far, s, wideSleeve = false) {
  const [sx, sy] = shoulder;
  const [wx, wy] = wrist;
  const lift = wy < sy - .7;
  const elbow = [
    sx + (wx - sx) * .46 + (far ? -.55 : -.2),
    sy + (wy - sy) * (lift ? .14 : .60) + (lift ? .65 : .45),
  ];
  const shoulderPx = point(sx, sy), elbowPx = point(...elbow), wristPx = point(wx, wy);
  const stroke = (a, b, color, width) => layer.line(...a, ...b, color, Math.max(1, Math.round(width*s)));
  const shade = far ? p.shade : p.coat;
  stroke(shoulderPx, elbowPx, p.shade, wideSleeve ? 2.5 : 2.05);
  stroke(elbowPx, wristPx, p.shade, wideSleeve ? 2.35 : 1.85);
  stroke(shoulderPx, elbowPx, shade, wideSleeve ? 1.6 : 1.2);
  const forearm = [
    elbow[0] + (wx - elbow[0]) * .73,
    elbow[1] + (wy - elbow[1]) * .73,
  ];
  stroke(elbowPx, point(...forearm), shade, wideSleeve ? 1.65 : 1.15);
  const cuffPx = point(...forearm);
  layer.px(...cuffPx, p.cuff);
  // At 31 × 32 a cuff has a rim, the glove has a thumb, and the elbow
  // has a lit seam. On the 15 × 16 figure the fist is a single pixel.
  if (s > 1) {
    layer.px(cuffPx[0], cuffPx[1] + 1, p.shade);
    layer.px(elbowPx[0], elbowPx[1] - 1, far ? p.coat : p.cuff);
    layer.rect(wristPx[0] - 1, wristPx[1], 2, 2, p.shade);
    layer.px(wristPx[0] + (far ? -1 : 1), wristPx[1] + 1, p.glove);
  }
  layer.px(...wristPx, p.glove);
}

function shield(layer, point, position, s, lifted) {
  const [x,y] = position;
  const tip = lifted ? .6 : -.25;
  const p = (u,v) => point(x + u + tip * v * .14, y + v);
  // Clipped corners, an inset vertical viewport and a visibly reinforced
  // foot identify Liskarm's rectangular shield even at the 15px scale.
  layer.poly([p(-2,-3.25),p(.8,-3.45),p(1.9,-2.4),p(1.7,2.65),p(.5,3.7),p(-1.85,2.7)], '#232636');
  layer.poly([p(-1.48,-2.58),p(.65,-2.8),p(1.1,-2.05),p(.95,2.13),p(.3,2.68),p(-1.2,2.02)], '#596172');
  layer.line(...p(-1.08,-1.94), ...p(.65,-2.04), '#99c4d9', Math.max(1,Math.round(s*.65)));
  layer.line(...p(-1,1.55),...p(.88,.98), '#34394e', Math.max(1,Math.round(s*.85)));
  if (s > 1) {
    layer.line(...p(-.88,-.9),...p(-.88,.65), '#707f94', 1);
    layer.px(...p(.85,1.94),'#c4d2db');
    layer.px(...p(-1.45,2.2),'#969fa8');
  }
}

function hose(rear, point, grip, s, recoil) {
  const [x,y] = grip;
  const points = [[3.1,10.8],[2.35,12.1],[2.8,14.1],[4.8,14.9],
    [6.05,14.55],[x-1.6,y+1.35+(recoil?.6:0)],[x-.7,y+.25]];
  for (let i=1;i<points.length;i++) {
    rear.line(...point(...points[i-1]), ...point(...points[i]), '#3d3e46', Math.max(1,Math.round(s*1.2)));
  }
  if (s > 1) {
    rear.line(...point(2.65,13.23),...point(3.35,14.17),'#94918a',1);
    rear.line(...point(4.05,14.45),...point(5.27,14.55),'#98948a',1);
  }
}

function medicalMount(hand, gear, rear, pt, g, joint, tilt, s, key, back) {
  const [gx,gy]=g, [jx,jy]=joint;
  const stroke = (layer,a,b,col,w) => layer.line(...pt(...a),...pt(...b),col,Math.max(1,Math.round(s*w)));
  const base=[back?7.8:7.1,7.2];
  stroke(rear,base,[jx,jy],'#475254',2);
  stroke(gear,[jx,jy],[gx,gy],'#48575b',1.8);
  stroke(gear,[jx,jy-.25],[gx,gy-.25],'#b4beb7',.7);
  const w=weaponPlane(gear,(u,v)=>pt(gx+u,gy+v),tilt,s);
  const tip=medNozzle(w,s>1);
  const bearing = pt(jx,jy);
  hand.rect(bearing[0]-s,bearing[1],Math.max(1,2*s),s,'#5d6768');
  hand.px(...bearing, '#bec7b5');
  if (key==='spray' || key==='hiss') {
    // Lamp only. The medical jet and the patient's hit belong to FX.
    hand.px(...w.tip(2.35), '#c5f5de');
  }
  return tip;
}

function drawIdle(p, args, pt, other, key) {
  const {f,s,back,hand,gear}=args;
  if (f === 0 || f === 5) return;
  if (p.prop==='medUnit') {
    // Only the scanner face slews; neither wheels nor chassis are painted.
    const lens = pt(f===2 || f===3 ? 11 : 10.5,7);
    gear.line(...pt(9,7),...lens,'#4a5558',Math.max(1,s));
    hand.px(...lens,'#a7d5cb');
    return;
  }
  if (p.prop==='bow') return; // The lowered ears and eyelids carry this idle.
  if (p.prop==='shieldgun') {
    if (f===2 || f===3) arm(hand,pt,[back?8.8:4.45,10],other,p,true,s);
    return;
  }
  const moving = ['ear','mantle','badge','scarf','brim','radio','rub'].includes(key);
  if (moving) arm(hand,pt,[back?6.3:4.65,9.85],other,p,false,s,p.prop==='durinStaff');
}

module.exports = function arms(args) {
  const {name,move,f,back,s,dx=0,dy=0,hand,gear,rear}=args;
  const p=actors[name];
  if (!p) throw new RangeError('Unknown operator: '+name);
  const sequence=p.keys[move] || (move==='tired' ? recovery[p.prop] : travel[p.prop][travelIndex[move]]);
  const keys=(sequence || 'rest').split(' ');
  const key=keys[Math.max(0,Math.min(f,keys.length-1))];
  const [gx,gy,tilt,lx,ly]=p.poses[key];
  // Detailed source is 31 × 32. Its coat closes on x=15, not x=14.
  const cx=s===2?.5:0;
  const pt=(x,y)=>[Math.round(x*s+dx+cx),Math.round(y*s+dy)];
  const grip=pt(gx,gy), g=[gx,gy], other=[lx,ly];
  const w=weaponPlane(gear,(u,v)=>pt(gx+u,gy+v),tilt,s);
  const lengths={blade:7.9,shieldgun:4.2,spear:8.3,bow:5.5,orchidStaff:7.2,nozzle:5.75,durinStaff:6.3,medUnit:4.75};
  if (move==='idle') {
    drawIdle(p,args,pt,other,key);
    return {grip,tip:w.tip(lengths[p.prop])};
  }
  if (p.prop==='medUnit') {
    return {grip,tip:medicalMount(hand,gear,rear,pt,g,other,tilt,s,key,back)};
  }

  const farShoulder=[back?5.1:4.6,10.05], nearShoulder=[back?9.15:9.7,9.9];
  const greetings=move==='deploy' || move==='victory';
  // A support fist has to meet the actual item. Non-gripping hands can
  // straighten a scarf, lift a hem or beckon independently of that item.
  let support=other;
  if (p.prop==='bow' && key!=='wave' && key!=='greet') {
    const a=tilt*Math.PI/180;
    support=[gx+2.6*Math.cos(a)-.4*Math.sin(a),gy+2.6*Math.sin(a)+.4*Math.cos(a)];
  } else if (p.prop==='nozzle' && key!=='radio' && key!=='salute') {
    const a=tilt*Math.PI/180;
    support=[gx+2*Math.cos(a)-.65*Math.sin(a),gy+2*Math.sin(a)+.65*Math.cos(a)];
  }
  const farLayer=back || p.prop==='shieldgun' ? rear : hand;
  arm(farLayer,pt,farShoulder,support,p,true,s,p.prop==='durinStaff');

  let tip;
  switch (p.prop) {
    case 'blade':
      // Scabbard follows the hip, not the striking hand.
      rear.line(...pt(6.8,11.2),...pt(2.3,15.4),'#343541',Math.max(1,s));
      rear.px(...pt(2.3,15.4),'#a59c79');
      tip=blade(w,s>1);
      break;
    case 'shieldgun':
      shield(gear,pt,other,s,['cover','sight','fire','kick','hail','wave'].includes(key));
      if (greetings && (key==='cover'||key==='hail'||key==='wave')) {
        const holster=weaponPlane(rear,(u,v)=>pt(8.7+u,12+v),59,s);
        tip=sidearm(holster,s>1);
      } else tip=sidearm(w,s>1);
      break;
    case 'spear':
      tip=spear(w,s>1);
      if (['command','up','beckon'].includes(key)) {
        const [a,b]=pt(gx+1,gy-4), v=key==='command'?1:-1;
        gear.poly([[a,b],[a+3*s,b-s],[a+5*s,b],[a+8*s,b-v*s],[a+6*s,b+2*s],[a+4*s,b+3*s],[a+2*s,b+2*s],[a,b+3*s]],'#1e3358');
        gear.poly([[a,b],[a+3*s,b-s],[a+5*s,b],[a+7*s,b],[a+5*s,b+2*s],[a+2*s,b+s],[a,b+2*s]],'#4d79d2');
        gear.line(a,b,a+3*s,b-s,'#ffda7a').line(a+3*s,b-s,a+5*s,b,'#ffe4ac');
        gear.px(a+3*s,b,'#fff2c7').px(a+4*s,b+s,'#efb04c');
      }
      break;
    case 'bow': tip=crossbow(w,s>1,key==='shot'); break;
    case 'orchidStaff': tip=orchidStaff(w,s>1); break;
    case 'nozzle':
      hose(rear,pt,g,s,key==='recoil');
      tip=waterNozzle(w,s>1);
      break;
    case 'durinStaff':
      tip=durinStaff(w,s>1,key==='gather'||key==='raise');
      break;
  }
  arm(hand,pt,nearShoulder,g,p,false,s,p.prop==='durinStaff');
  // Metalwork occludes a shield hand; two-handed weapons need a visible
  // fingertip wrapped over the foregrip even in the rear view.
  if (p.prop==='bow' || p.prop==='nozzle') {
    hand.px(...pt(...support),p.glove);
  } else if (p.prop==='shieldgun' && !back) {
    const rim=pt(lx-.85,ly-.8);
    hand.px(...rim,'#8792a8');
  }
  return {grip,tip};
};
