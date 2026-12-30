'use strict'
// Additional handheld props. Coordinates follow the grip, not the world.
// Every prop returns its own emitter socket to keep the cast start attached.
const I='#18172b',M='#565872',L='#e1f4ff',O='#e6a859',W='#fffcea'
const similar={pistol:'cat',bow:'forest',axe:'winter',fists:'tiger',dual:'amber',claws:'tiger',kukri:'short',twin:'short',bot:'castle',arrow:'archer',knife:'emberknife',staff:'owl'}
module.exports=function extra(w,type,color,key,hot,gear) {
 const {bead:B,fill:P,strip:S,fleck:F,hi,to}=w
 const gl=hot?W:color
 if(similar[type])return gear(w,similar[type],color,key,hot)
 function shaft(start=-2,end=6){
   S(I,1.35,start,0,end,0);S(M,.5,start,0,end,0)
   F(color,start);F(O,end-1)
 }
 switch(type){
  case 'hammer':case 'mace':case 'wrench':case 'fork':
   shaft(-2,6)
   if(type==='wrench'||type==='fork'){
     const tip=type==='fork'?6.25:7.6;B(I,5,0,1.6);B(M,5,0,1.15)
     for(let side of [-1,1]){S(I,1.5,5,side,6,side*1.55,tip,side);S(L,.5,5,side,6,side*1.55,tip,side)}
     F(gl,5,0)
   }else{
     P(I,3,-3,7,-3,7.8,-1.6,7.8,1.6,7,3,3,3)
     S(M,2.3,5,-2,5,2);S(L,.6,3,-2,7,-2);S(color,.8,6,-1,6,2)
     if(type==='mace')for(let i=-2;i<=2;i+=2)S(gl,.6,7,i,8,i)
     if(hot)F(W,6,1)
   }
   return to(7)
  case 'spear':case 'glaive':case 'flag':case 'scythe':
   shaft(-4,7.4)
   if(type==='flag'){
     P(I,2,-.1,6,-.1,7,3,5,2.86,2.5,4.2);P(color,2.5,.6,5.7,.6,6.5,2.43,3.4,3.1);F(W,4,1.6)
   }else if(type==='scythe'||type==='glaive'){
     P(I,5,-2,8,-1,7.65,2.4,4.5,5.6,6,2.1)
     S(L,.7,5.1,-1.55,7.1,-.2,7,2,4.5,5.6)
     S(gl,.8,7,-1,6,2)
   }else {
     P(I,4.7,0,6.54,-1.4,9.1,0,6.6,1.5)
     S(L,.86,5.33,0,8.9,0);F(gl,6.5,.8)
   }
   return to(8,0)
  case 'great':case 'saw':case 'saber':case 'club':case 'katana':case 'scissors':case 'cleaver':case 'cane':
   shaft(-1,6);S(O,1,1.4,-1.8,1.4,1.8)
   if(type==='saw'){
     B(I,5,0,3);B(M,5,0,2.35);B(I,5,0,1.37);F(gl,5)
     for(let a=0;a<6;a++)F(hot?gl:L,5+Math.cos(a*1.05)*3,Math.sin(a*1.05)*3)
   }else if(type==='katana'||type==='saber'||type==='cane'){
     S(I,1.6,1,0,5,-.3,8.4,-1.45);S(hot?gl:L,.58,1,.1,5,0,8.4,-1.45)
   }else{
     P(I,1,-1.4,6.2,-1.58,8.88,0,7.72,1.62,1,1.24)
     P(M,2,-.9,6,-1.05,8.48,0,7,1,1.9,1)
     S(L,.65,2,1,7,1,8.44,0);S(gl,.5,2,-.55,6,-.55)
   }
   return to(8)
  case 'whip':case 'tail':
   shaft(-.7,2.5);S(I,1.45,2,0,4,-1.22,6,-1.1,6.9,1,8.2,1.4)
   S(gl,.65,2,0,4,-1.22,6,-1.1,6.9,1,8.2,1.4)
   return to(8,1.4)
  case 'shell':case 'shield':case 'sawshield':case 'barricade':case 'pan':
   if(type==='pan'){S(I,1.3,-.6,0,3,0);B(I,4,0,3);B(M,4,0,2.45);B(I,4,0,1.83);S(O,1.2,3.4,.5,5,.5);F(W,4,0);return to(5)}
   if(type==='sawshield'){
     P(I,-2,-4,5,-1,-1,5);P(M,-1.33,-3,4,-.61,-.44,4)
     S(L,.61,-1.9,-3.5,4.6,-.54,-.78,4.68,-1.9,-3.5)
   }else{
     P(I,-1,-4,2.8,-4,3.71,-3,3.66,3,1,4.45,-1,3.54)
     P(M,-.5,-3.42,2.4,-3.42,3,-2.68,3,2.65,1,3.7,-.5,2.82)
     S(L,.62,0,-3,2.63,-2.75,3,1)
   }
   B(I,1,0,1.57);B(color,1,0,.88);F(gl,1,0);return to(3)
  case 'injector':case 'rifle':case 'harpoon':case 'launcher':case 'cannon':case 'minigun':case 'rail':case 'bowgun':case 'jet':
   shaft(-2,7.42)
   if(type==='injector'){
     S(I,2.5,1,0,4.5,0);S(L,1.7,1,0,4.5,0);S(color,1,2,0,4,0);F(L,7,0)
   }else{
     const heavy=['launcher','jet','minigun','cannon'].includes(type)
     S(I,heavy?3.4:2.37,-1,0,heavy?6:4,0);S(M,1.1,0,-.25,5,-.25)
     S(L,.62,1,-1.1,4,-1.1)
     if(heavy){S(I,3.32,6,0,7,0);S(color,1.2,6,-1,6,1)}
     if(type==='rifle')S(I,1.6,0,-2,2.8,-2)
     if(type==='bowgun'||type==='harpoon')S(O,1.1,3,-3,5,0,3,3)
     S(I,1.34,.6,0,1.33,2.22);F(gl,7.38)
   }
   return to(7.42)
  case 'hook':case 'dart':case 'disc':case 'bomb':case 'trap':
   if(type==='hook'){
     S(I,1.5,0,0,4,0,5,-1,4,-2,3,-2);S(O,.7,0,0,4,0,5,-1,4,-2,3,-2)
     return to(5,-1)
   }
   if(type==='dart'){S(I,1.5,0,0,4,0);F(gl,4,0);return to(4)}
   B(I,1,0,2.26);B(M,1,0,1.65);B(color,1,0,1.04);F(W,1,0)
   if(type==='bomb')S(gl,.6,2,0,3.33,-1)
   return to(2)
  case 'tablet':case 'book':case 'scroll':case 'radio':
   P(I,-1,-2,2.8,-2,2.8,2.03,-1,2);P(type==='tablet'?M:L,0,-1.4,2,-1.4,2,1.44,0,1.44)
   S(color,1,-.6,-1.75,-.6,1.55);F(gl,1,0);return to(2)
  case 'crystal':case 'vial':case 'drone':
   if(type==='vial'){B(I,1,0,1.8);B(color,1,0,1.3);S(O,1.1,2,0,3.3,0)}
   if(type==='crystal'){P(I,.4,0,2,-1.75,4.6,0,2,1.75);S(color,1.33,1,0,4,0)}
   if(type==='drone'){S(I,1.5,2,-3,2,3);S(L,.6,2.65,-3,2.65,3);B(M,2,0,1.71);B(color,2,0,1.09)}
   F(W,2,0);return to(2.5)
  case 'mic':case 'drum':case 'lyre':case 'violin':case 'harp':case 'horn':case 'flute':case 'fan':
   S(I,1.4,-1,0,3.5,0);S(O,.61,-1,0,3.5,0)
   if(type==='mic')B(I,3,0,1.5)
   else if(type!=='flute')for(let k=-1;k<=1;k++)S(color,.9,1,0,3.25,2*k)
   F(gl,3,-.34);return to(3.4)
  case 'frost':case 'serpent':case 'flower':case 'brush':case 'cage':case 'bell':case 'wave':case 'relic':case 'wind':case 'scepter':case 'umbrella':case 'lantern':
   shaft(-2,5.5)
   if(type==='brush'){P(I,3,-1.4,6,-1.1,8,0,4.4,1.52);S(L,1.4,4.5,0,6.5,0);F(color,7);return to(7)}
   for(let side of [-1,1]){
      S(O,.79,3.5,0,5,side*2.14,6.4,side*(type==='bell'?2.2:1.05))
      if(type==='flower')B(color,5,side*2.03,1)
      if(type==='cage')S(O,.6,6.4,side*1.05,7,0)
      if(type==='umbrella')S(gl,1,4.2,side*3.7,5.7,side*2.55,6,0)
   }
   B(I,5.4,0,1.35);B(color,5.4,0,1.01);F(gl,6.22,0);return to(6.43)
  default:throw Error('Unknown equipment '+type)
 }
}
