'use strict'
// Independent five-cell world layer, anchored at the near edge of the first cell.
// Standard actor and FX atlases remain compatible with the first release.
const {Cel,saveAse}=require('./cel')
const {burn}=require('./fx')
const {palettes,mark}=require('./fx-ink')
module.exports=function field(prefix,s) {
 const p=palettes['伊芙利特']
 const w=80*s,h=32*s,atlas=new Cel(0,0,w*4,h),frames=[]
 const layers=['地面余烬','火舌','热星'].map(name=>({name,visible:true}))
 for(let f=0;f<4;f++){
   const slabs=layers.map(()=>new Cel(0,0,80,32))
   const [base,flame,glow]=slabs
   base.rect(0,18,80,8,p.d+'af').rect(0,20,80,5,p.m+'c4')
   flame.rect(0,21,80,3,p.b)
   for(let i=0;i<13;i++){
    const x=5+Math.round(i*69/12)
    const height=[11,16,9,13,19,10,14][(i*3+f)%7]
    burn(flame,x,22,p,height,i===12?1:2+Math.round(Math.sin(i+f)))
    if((i+f)%3===1) mark(glow,x,21-height,'ember',p)
    if((i+f)%2===0)glow.line(x-3,22,x+3,22,p.w)
   }
   const cels=slabs.map(a=>{
     if(a.lost||a.empty)throw Error('invalid world layer at '+f+' '+a.lost)
     return new Cel(0,0,w,h).paste(a,0,0,s)
   })
   frames.push({duration:250,cels})
   cels.forEach(c=>atlas.paste(c,f*w,0))
 }
 atlas.save(prefix+'_field.png')
 saveAse(prefix+'_field.aseprite',{w,h,layers,frames,tags:[{name:'burn_5x1',from:0,to:3,loop:true}]})
 return {sheet:prefix.split(/[\\/]/).pop()+'_field',frameSize:[w,h],columns:4,cellSize:16*s,range:[5,1],origin:[0,22*s],centers:[8,24,40,56,72].map(x=>[x*s,22*s]),ms:[250,250,250,250],loop:true}
}
