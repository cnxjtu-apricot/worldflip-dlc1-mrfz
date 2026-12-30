'use strict'
// Profiles follow each operator's original costume, simplified for the two pixel scales.
// Local coordinates follow the moving fist. The two views share a world-facing exit.
const ink='#19172b',coal='#333245',edge='#636577',mist='#939bb1',light='#e1edff',ice='#99e3f4',gold='#f7bd59',bone='#f4ead9'
function plane(layer,pt,x,y,degrees,s) {
  const a=degrees*Math.PI/180, c=Math.cos(a),d=Math.sin(a)
  const to=(u,v=0)=>pt(x+c*u-d*v,y+d*u+c*v)
  return {
    to, hi:s===2,
    strip(col,width,...p){for(let i=2;i<p.length;i+=2)layer.line(...to(p[i-2],p[i-1]),...to(p[i],p[i+1]),col,Math.max(1,Math.round(s*width)))},
    fill(col,...p){let xy=[];for(let i=0;i<p.length;i+=2)xy.push(to(p[i],p[i+1]));layer.poly(xy,col)},
    fleck(col,u,v=0){layer.px(...to(u,v),col)},
    bead(col,u,v,r){layer.circle(...to(u,v),s*r,col)}
  }
}
function wand(w,style,c) {
  const {strip:l,bead:o,fill:p,fleck:d,hi,to}=w
  l(ink,1.2,-3.3,0,5.7,0)
  if(hi)l(edge,.5,-3.3,-.25,4.7,-.25)
  d(c,-3.25)
  switch(style) {
    case 'ember': // 12F. A pale ember sits in the fork of the graphite focus.
      p(ink,3.4,0,5,-1.45,7,-1.2,6,.1,7,1.25,5,1.4)
      l(mist,.5,4.1,-.25,5.4,-1.2,6.4,-1.1)
      d(gold,4)
      o('#c25523',6.,0,1)
      d('#fff4b2',6.2)
      return to(6.2)
    case 'sun': // Hibiscus. Open gold sun, blue neck and a pendant drop.
      l('#5a8aba',1.2,-2,0,4,0)
      l('#52405a',.6,3.8,-1,3.8,1)
      for(const sign of [-1,1]){
        p('#b06e2e',4.5,0,5.7,2.15*sign,6.7,0)
        p('#b06e2e',5,0,6,1*sign,7.95,0)
        l('#ffda77',.55,4.6,0,5.72,1.44*sign,7.35,0)
      }
      if(!hi){d('#ffda77',5.72,-2);d('#ffda77',5.72,2)}
      o('#73433b',5.9,0,1.1)
      d('#ffedac',5.9)
      d('#95e8f2',3.95,.12)
      return to(5.9)
    case 'owl': // Ptilopsis. A black ring, with the amber pupil set off center.
      o('#1c202e',5.7,0,2.02)
      l(edge,.65,4.45,-1.1,5.35,-1.75,6.55,-1.4)
      l(mist,.5,5.8,1.75,7,.9)
      l('#585665',.8,5.7,0,7.4,0)
      o('#fe9d1f',6.35,0,.94)
      d('#fff9cc',6.35)
      d('#fc732a',3.5)
      return to(6.35)
    case 'volcano': // Eyjafjalla. Bent dark top with a red core and ribbon.
      l('#895e58',.7,-3,-.2,3.9,-.2)
      p('#362330',3.9,0,5,-1.3,6.4,-1.4,7.1,-.45,6.78,.8,5.4,1.2)
      l('#735057',.6,4.1,-.5,5.5,-1.,6.35,-.7)
      l('#dc3942',.75,4,.3,3,1.75,2.3,1.5,1.,2.18)
      d('#ffbfb5',4.35)
      o('#e95538',5.65,0,.8)
      d('#ffdfa6',6,-.1)
      return to(5.98)
    case 'orbit': // Angelina. Burgundy staff, flanged crown and floating focus.
      l('#a23e37',.8,-2.8,-.3,3.55,-.3)
      p('#292231',3.25,-1.25,4.7,-1.,5.9,-1.63,6.45,-1.,5.77,0,6.53,1.2,5,1.3,3.3,.95)
      l('#988580',.6,3.42,-1,4.8,-.7,5.95,-1.27)
      l('#db9071',.64,3.6,-1,3.6,1)
      l('#ee8573',.7,5,.1,6,.1)
      o('#a85450',7.4,0,.72)
      d('#ffe8b8',7.45)
      return to(7.4)
  }
}
function folio(w,open,c) {
  const {fill:p,strip:l,fleck:d}=w
  if(open){
    p(ink,-.6,-.1,-.1,-2.22,3.38,-2.05,2.96,0,3.35,2,0,2.02)
    p('#9c6654',.12,-1.85,3,-1.55,2.7,-.18,3,1.66,.2,1.63)
    l('#ffe6b9',.7,.55,-1.15,2.72,-1.23)
    l(bone,.7,.55,1.1,2.7,1.08)
    l(c,.55,.35,0,2.85,0)
    d(c,1.35,-1)
    return w.to(2.82)
  }
  p(ink,-.75,-1.3,2.3,-1.48,2.2,1.07,-.88,1.18)
  l('#715159',.65,-.35,-1,1.7,-1)
  l('#d0bcb7',.5,2,-1,2,.65)
  d(c,.7,0)
  return w.to(2)
}
function sword(w,style,c,hot){
  const {fill:p,strip:l,hi,fleck:d,to}=w
  // Three complete blade silhouettes and their shorter off-hand counterparts.
  l(ink,1.2,-1.85,0,1,0)
  d(c,-1.9)
  const gleam=hot?'#fff9da':light
  if(style==='wire'){
    l(ink,1,1,0,7.5,0)
    l(hot?'#ff813e':'#ce8c5a',.6,1,-.55,7.4,-.36)
    if(hi)l(gleam,.5,1.2,-.72,6.9,-.62)
    l('#966047',.85,-.85,0,-.2,1.2,1.1,.85,1.1,-1.2)
    d('#ffd073',1.1,-1.15)
    return to(7.5,-.3)
  }
  if(style==='mist'){
    p(ink,.5,-.5,4.8,-.43,7.55,-1.33,6.3,-.2,1.4,.75)
    l(hot?ice:'#7c9fc0',.75,.8,-.3,5.2,-.4,7.6,-1.2)
    if(hi)l(light,.5,2,.2,5,.05,7.5,-1.1)
    l(mist,.7,.96,-.85,1.12,.9)
    return to(7.55,-1.2)
  }
  if(style==='violet'){
    p(ink,.6,-1,5.65,-1.2,7.95,-.32,6.28,.75,.65,.7)
    l('#65385e',.8,1.4,-.37,6.3,-.48)
    l(hot?'#ffd4f9':'#c0abc1',.56,1.16,.6,6.52,.48,7.83,-.3)
    l('#c2a9a7',.72,.62,-1.34,1.24,.05,.65,1.22)
    d('#eb6bb4',1.)
    return to(7.95,-.32)
  }
  if(style==='fang'){
    p(ink,.5,-.74,4,-.78,5.7,-1.32,6.94,-2.24,6.5,-.39,5.4,.36,1,.71)
    l(hot?'#b9dafa':'#8f95a6',.77,1.1,.25,5.44,-.01,6.65,-1.65)
    if(hi)l('#eeebe3',.45,5.85,-.68,6.8,-2)
    l('#6a6a77',.82,.87,-1.24,1.2,1.04)
    d(c,.73)
    return to(6.94,-2.22)
  }
  if(style==='emberknife'){
    p(ink,.43,-.62,4,-.55,4.96,-1.15,4.8,.1,.44,.97)
    l('#cdc5ce',.55,.9,.51,4.,.2,4.92,-1.02)
    l(c,.7,.8,-.79,.8,1.22)
    return to(4.94,-1)
  }
  const len=style==='amber'?7.15:5.18
  p(ink,.51,-.73,len-1.2,-.85,len,0,len-1.32,.7,.43,.48)
  l(style==='amber'?(hot?'#ffe398':'#fbae45'):mist,.76,1,-.07,len-.63,-.1)
  if(hi)l(gleam,.5,1.5,-.42,len-.94,-.48,len,0)
  l(style==='amber'?edge:c,.63,1.,-1.2,.8,1.2)
  return to(len)
}
function pole(w,style,c,hot) {
  const {fill:p,strip:l,fleck:d,hi,to}=w
  l(ink,1.25,-4.05,0,5.4,0)
  if(hi)l(edge,.45,-3.72,-.33,4.9,-.33)
  d(c,-4.1)
  switch(style){
    case 'rally': // Vanilla. Ember edge, staggered rings, notch behind the point.
      p(ink,3.15,-.85,5.25,-.85,7.92,.07,5.95,.65,5,2.08,2.8,2.37,3.9,.66)
      l(edge,.72,4,-.26,6.35,-.2)
      l(hot?'#ffb460':'#d4693e',.55,3.2,2.22,4.88,1.98,5.95,.7)
      l('#ebc244',.69,3,-.8,3,.7)
      d('#fbdaa3',5,-.85)
      d(light,7.78)
      return to(7.85)
    case 'plume':
      p(ink,4,-.28,5.58,-1.03,7.8,0,5.3,.9)
      l(hot?'#fff1ac':'#cecfda',.6,5,-.72,7.9,0)
      l('#aa8256',.65,4.58,-.62,4.58,.65)
      l(bone,.71,4.4,.14,2.82,1.3,1.9,1.52)
      d('#ffb747',3.55,.9)
      return to(7.88)
    case 'winter':
      p(ink,3.58,-1.12,5.92,-1.2,5.73,.01,7.24,1.58,5.84,2.37,3.4,2.51,2.57,1.67,4.05,.62)
      l('#7e4143',.79,3.6,.32,5.32,.46,6.52,1.61)
      l(hot?'#ffcdc2':'#bcb3b6',.55,2.58,1.63,4.5,2.48,6.12,2.18,7.15,1.62)
      l('#cf4b50',.63,3.5,-1.1,3.48,.9)
      d('#ffa38e',4.4,.73)
      return to(6.88,1.82)
    case 'lion':
      p(ink,2.5,-1.91,3.1,-2.41,6.23,-2.37,6.75,-1.93,6.81,2.2,6.02,2.54,3.,2.4,2.5,2.1)
      p('#444052',3,-1.89,6.1,-1.9,6.2,1.81,3.1,1.9)
      l('#867675',.66,3.1,-2.17,6.16,-2.2)
      l('#bda382',.68,3.1,1.97,6.15,1.99)
      l('#221e35',.9,4.62,-1.86,4.55,1.92)
      l('#987251',.71,2.6,0,4.5,-1.15,6.44,0,4.5,1.14,2.6,0)
      d(hot?'#fff49c':'#ffc35b',4.5,0)
      return to(5.86,2.41)
  }
}
function rampart(w,kind,c,power) {
  const {strip:l,fill:p,fleck:d,hi,to}=w
  if(kind==='noir'){
    p(ink,-2.3,-4,1.5,-4.2,2.25,-3.48,2.25,3.52,1.5,4.07,-2.3,3.85)
    p('#3d4654',-1.65,-3.52,1.59,-3.62,1.46,3.33,-1.58,3.19)
    l('#718091',.65,-1.6,-1.75,1.75,-1.9)
    l('#6e7985',.5,1.78,-3.55,1.78,3.22)
    l('#24273b',.85,-1,-1,1,-1)
    l(power?ice:c,.55,-1,1.84,0,.11,1,1.72,-1,1.84)
    if(hi)d('#202737',0,1.22)
    return to(2.24)
  }
  if(kind==='cardi'){
    p(ink,-2.36,-3.25,.9,-3.65,2.02,-3.16,2.12,2.21,1.3,3.18,-1.84,3.54)
    p('#254472',-1.73,-2.81,1.36,-2.91,1.37,2.56,-1.42,2.77)
    l('#84a5cd',.56,-1.7,-2.8,1.55,-2.96)
    l(power?'#c9fff2':'#a7dcec',.94,-1,-1.96,.64,-1.98)
    l(bone,.65,-1.6,.55,-.2,1.68,1.41,.41)
    d(power?'#acffc9':'#ff8183',-.2,.38)
    return to(2.12)
  }
  p(ink,-2.43,-3.4,2,-3.49,2.32,2.84,.97,3.72,-1.7,3.54,-2.28,2.99)
  p('#444451',-1.91,-2.66,1.58,-2.66,1.62,2.69,-1.75,2.85)
  l('#c6c2bd',1.05,-1.97,-2.79,1.93,-2.68)
  l('#898c98',.51,-1.92,-1.94,1.84,-1.83)
  l(power?'#ffd785':'#b6644b',.62,-1.28,1.91,.04,-.26,1.19,1.88)
  l('#d6b587',.6,-1.58,2.88,1.51,2.66)
  if(hi)for(let x=-1;x<1.3;x+=.94)d('#525366',x,-2.28)
  return to(2.32)
}
function arch(w,kind,c,key) {
  const {strip:l,fill:p,fleck:d,hi,to}=w
  const long=kind==='ranger', cross=kind==='archer', fly=key==='loose'||key==='twin'
  if(cross){
    p(ink,-2,-.48,5.94,-.7,6.1,.44,.84,.73,-1.93,.98)
    l('#79728c',.6,-1.65,-.52,4.86,-.48)
    l('#b2a8c9',.44,2.2,-2.84,fly?4:.14,-.15,2.2,2.71)
    l('#292339',1.1,2.3,-2.89,4.64,-.88,4.81,1,2.35,2.64)
    l('#aaa6c8',.5,2.55,-2.84,4.46,-.99)
    l('#847ea1',.51,4.55,1.,2.27,2.79)
    d('#c7b5ea',4.91,0)
    d(c,5.9,0)
    return to(5.96)
  }
  const tall=long?5.1:5.55, up=long?-2.37:-1.89
  const brace=fly?-.89:key==='draw'?-5.36:-3.51
  l(long?'#91a3b8':'#cdbba8',.44,up,-tall,brace,0,up,tall)
  for(const sign of [-1,1]){
    if(long) {
      l(ink,1.35,0,0,-.1,sign*2.16,-1.93,sign*4,-2.59,sign*5.08)
      l('#cdceda',.76,.24,.56*sign,-.1,2*sign,-1.19,3.22*sign)
      d('#5b738d',-.1,1.08*sign)
    } else {
      l(ink,1.22,0,0,.51,sign*1.88,-1.74,sign*4.45,-1.89,sign*5.47)
      l('#c88d58',.6,.53,.74*sign,.59,1.93*sign,-.8,3.85*sign)
      l('#e7bc8f',.54,-1.4,4.48*sign,-1.64,5.21*sign)
    }
    d(c,.26,sign*1.66)
  }
  if(!fly){
    l('#cacfde',.53,brace,-.25,1.81,-.26)
    d(c,2.12)
  }
  return to(1.94,-.25)
}
function pulse(w,kind,c,flash) {
  const {strip:l,fill:p,fleck:d,hi,to}=w
  switch(kind){
    case 'cat':
      p(ink,-1.03,-1.24,4.37,-1.13,4.41,.38,1.14,.42,.39,1.73,-.74,1.45)
      l('#879da8',.78,-.66,-.99,3.98,-.96)
      d('#b6b07c',.56,-.57)
      l('#9cbbb6',.48,3.2,-.4,4.11,-.4)
      d(flash?bone:c,4.28,-.83)
      return to(4.37,-.75)
    case 'angel':
      p(ink,-1.79,-1.25,2.9,-1.34,3.41,-.88,5.42,-.65,5.7,.44,2.92,.63,3.07,1.84,1.46,1.72,1.07,.4,-1.33,.44)
      l('#b9915c',1.02,-1.58,-.74,2.61,-.79,3.23,-.47)
      l('#e6cf9b',.56,-1.25,-1.2,1.57,-1.2)
      l('#a56d42',.64,1.98,.4,2.38,1.7)
      d('#ea3539',-.82)
      d(flash?'#ffec9c':'#95a3b3',5.54,-.3)
      return to(5.62,-.27)
    case 'burn':
      p(ink,-1.54,-1.47,.69,-1.63,1.3,-.84,3.45,-.86,4.79,-1.4,7.17,-.74,7.25,.81,4.8,1.39,3.67,1,-1.72,.86)
      l('#e4d8bc',1.18,-1.2,-.96,1.12,-.68,3.71,-.52)
      l('#7e7276',.66,1.43,.58,4.3,.6)
      l('#c64d26',.78,4.47,-.95,4.47,.92)
      l('#8f7874',.51,5.1,-1.09,6.7,-.86)
      l('#d9b87d',.64,5.37,.11,6.5,.11)
      d(flash?'#ffffff':c,7.13,0)
      return to(7.18)
  }
}
function gear(w,type,c,key,hot){
  const {strip:l,fill:p,fleck:d,bead:o,hi,to}=w
  switch(type) {
    case 'ember':case 'sun':case 'owl':case 'volcano':case 'orbit':
      return wand(w,type,c)
    case 'smoke':case 'book':
      return folio(w,key==='spell'||key==='lift'||key==='burst'||key==='focus'||hot,c)
    case 'fang':case 'mist':case 'violet':case 'wire':case 'short':case 'emberknife':case 'amber':
      return sword(w,type,c,hot)
    case 'rally':case 'plume':case 'winter':case 'lion':
      return pole(w,type,c,hot)
    case 'noir':case 'cardi':case 'beagle':
      return rampart(w,type,c,hot)
    case 'ranger':case 'archer':case 'forest':
      return arch(w,type,c,key)
    case 'cat':case 'angel':case 'burn':
      return pulse(w,type,c,hot)
    case 'star':
      for(const s of [1,-1]){
        p(ink,0,0,1.5*s,-1.45*s,4.45*s,-.25*s,4.8*s,.5*s,1.86*s,.47*s)
        p(ink,0,0,1.42*s,1.41*s,.34*s,4.14*s,-.47*s,4.46*s,-.43*s,1.16*s)
        l(mist,.65,1.7*s,.2*s,4.24*s,.24*s)
        l(mist,.65,-.09*s,1.47*s,-.28*s,4.26*s)
      }
      o('#373847',0,0,1.62)
      o('#95abcc',0,0,.81)
      d(ink,0)
      return to(0)
    case 'fate':
      o('#201f42',1.69,0,2.)
      o('#3f5588',1.67,0,1.48)
      o('#748bcd',1.87,-.43,.86)
      d(hot?'#ffe7f5':'#c2d1fd',2.35,-.58)
      d('#85e8e7',1.1,.91)
      return to(1.7)
    case 'cards':
      for(let t=-1;t<=1;t++){
        p('#7e4b46',-.19,t*.65-.35,2.63,t*1.52-.31,2.61,t*1.52+.3,0,t*.65+.46)
        l('#efcf9d',.45,.31,t*.65,2.28,t*1.52)
        d(c,1.8,t*1.21)
      }
      return to(2.51)
    case 'tiger':
      p('#171724',-.6,-1.08,1.35,-1.63,2.07,-.85,1.95,1.32,-.72,1.23)
      l(edge,.75,.35,-.87,1.53,-.81)
      for(const v of [-1.7,.12,1.79]){
        l(ink,.92,1,v,3.56,v-.2)
        l(hot?c:'#c3c9d1',.5,1.41,v-.25,3.5,v-.4)
        d(hot?'#cbeff2':light,3.48,v-.41)
      }
      return to(3.5,-.51)
    case 'castle':
      p('#292332',-.8,-1.8,2.14,-1.93,3.4,-.8,3.38,.8,2.5,1.75,-.9,1.86)
      p('#756854',-.55,-1.31,2.33,-1.24,2.71,1.2,-.45,1.27)
      l('#b9aa89',.77,-.65,-1.41,2.24,-1.47)
      l('#403742',1.,2.76,-.88,2.82,1.1)
      l('#ffb92d',.6,-.3,.75,.64,-.54)
      d(hot?'#fff8c4':'#fa5840',2.52,.03)
      return to(3.3)
    default: return require('./expedition-gear')(w,type,c,key,hot,gear)
  }
}
module.exports={plane,gear}

