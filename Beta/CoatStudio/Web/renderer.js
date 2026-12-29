// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// Mewtip / 形象研究 / 自定义花色提案。补充两套概念花色和额纹，轮廓仍随站、坐骨骼绘制。
// Joint projections come from the original Swift renderer, in desktop points.
const poses=__POSES__;
const PI=Math.PI, TAU=PI*2, cap=(n,min,max)=>Math.min(max,Math.max(min,n)), mix=(a,b,t)=>a+(b-a)*t;
const ease=t=>{t=cap(t,0,1);return t*t*(3-2*t)};
function RGB(hex){return [1,3,5].map(i=>parseInt(hex.slice(i,i+2),16))}
function blend(a,b,k){let c=RGB(b);return '#'+RGB(a).map((v,i)=>Math.round(mix(v,c[i],k)).toString(16).padStart(2,'0')).join('')}
const lightness=h=>{let [r,g,b]=RGB(h);return 0.299*r+0.587*g+0.114*b}
const ink='#191820',cream='#FFF9EB',gold='#F6B847',amber='#E98835',chalk='#FFFCF3';
function mark(where,x,y,r,c,shape='cloud'){return {where,x,y,r,c,shape}}
function coat(id,base,eye=gold,details={}){
 return {id,base,eye,el:null,er:null,paw:null,tail:null,tip:null,marks:[],...details}
}
const starters=[
 coat(0,'#14141C'),
 coat(1,'#E89E4E','#B7BA57',{paw:'#FFDFB3',tip:'#FFE7C5'}),
 coat(2,chalk,'#9FBD67',{el:'#252430',er:'#252430',tail:'#252430',tip:chalk,marks:[
   mark('face',-10,-7.1,12,'#252430'),mark('face',11,-9.6,10,'#252430','round'),mark('body',-9,-5.3,11,'#252430')]}),
 coat(3,'#768397','#F6B454'),
 coat(4,'#FFFEFB','#7BC0DE'),
 coat(5,'#FFFBF1','#ECA74C',{el:'#30282A',er:'#EF903C',tail:'#31292B',tip:'#EF903C',marks:[
   mark('face',-9.7,-4.1,11.6,'#30282A'),mark('face',11.4,-7.9,10.6,'#EF903C','round'),
   mark('body',-11.4,-5,9.1,'#31292B','round'),mark('body',-2.6,-2.2,7.15,'#EF903C')]})
]
starters.push(
 coat(6,'#AA9177','#B8BF54',{paw:'#F8DEB8',tip:'#4A3937'}),
 coat(7,'#F3E1C7','#7FC5ED',{el:'#614845',er:'#614845',tail:'#725852',tip:'#514047',paw:'#83655D'}))
const coatNames=['黑猫','橘虎斑','奶牛猫','蓝灰猫','白猫','三花猫','狸花猫','重点色']
const clone=v=>JSON.parse(JSON.stringify(v))
const ell=(x,y,rx,ry=rx)=>{let p=new Path2D();p.ellipse(x,y,rx,ry,0,0,TAU);p.closePath();return p}
function tube(path,x,y,X,Y,d){
 let angle=Math.atan2(Y-y,X-x)
 path.moveTo(x+Math.cos(angle+PI/2)*d/2,y+Math.sin(angle+PI/2)*d/2)
 path.arc(x,y,d/2,angle+PI/2,angle+1.5*PI)
 path.arc(X,Y,d/2,angle-PI/2,angle+PI/2)
 path.closePath()
}
const bands=data=>{let p=new Path2D();data.forEach(row=>tube(p,...row));return p}
const shapes={
 cloud:'M-.94 -.14 C-1.07 -.55 -.54 -.97 -.21 -.88 C.14 -1.14 .82 -.94 .83 -.53 C1.22 -.16 .93 .35 .69 .45 C.55 .96 .08 1.02 -.26 .76 C-.64 1.07 -1.22 .4 -.94 -.14 Z',
 round:'M-.96 -.32 C-.76 -1.01 .16 -1.09 .69 -.67 C1.2 -.26 1.04 .56 .43 .83 C-.27 1.1 -.75 .8 -.91 .38 C-1 .18 -1.04 -.1 -.96 -.32Z',
 heart:'M0 -.53 C-.57 -1.33 -1.44 -.4 -.74 .25 L0 .96 L.74 .25 C1.44 -.4 .57 -1.33 0 -.53Z'
}
function stamp(m){
 const p=new Path2D(),mat=new DOMMatrix().translate(m.x,m.y).scale(m.r)
 p.addPath(new Path2D(shapes[m.shape]),mat);return p
}
const ear=new Path2D('M-7 0 Q-.1 -14.8 3.3 -15.1 C5.9 -15.5 6 -1 5.45 7 Z')
const pupilInk='#121017'
const bodyLine=new Path2D('M-12.8 7 C-9.2 14.8 9.2 14.8 12.8 7')
const hair=new Path2D('M-3 -2 L3 -10.1 L4 1.6Z')
function makeGeometry(p){
 let tail=new Path2D(),tip=new Path2D(),ring=new Path2D()
 for(let i=1;i<p.tail.length;i++){
   let t=(i-.5)/(p.tail.length-1),line=[...p.tail[i-1],...p.tail[i],6+1.55*p.gaze[5]-3.48*t*t]
   tube(tail,...line)
   if(t>.76)tube(tip,...line)
   if((t>.50&&t<.59)||(t>.26&&t<.36))tube(ring,...line)
 }
 let head=ell(0,0,15.4,13.05),faceMat=new DOMMatrix(p.face)
 let ears=[-1,1].map(dir=>{
   let a=p.gaze[0],angle=(dir>0?.2:.02)+.19*p.gaze[3]
   return new DOMMatrix().scale(dir,1).translate(9-7.42*a*a,-6.7+dir*a*.55).rotate(angle*180/PI)
 })
 let legs=p.legs.map(l=>{let sh=bands(l.paths)
 let toe=ell(...l.toe,4.12+.61*Math.abs(p.gaze[4])-.67*l.far,3.275-.35*l.far)
 sh.addPath(toe);return {sh,toe,far:l.far}})
 let body=bands(p.trunk)
 let [[x,y],[X,Y]]=p.axis
 let torsoFrame=new DOMMatrix().translate((x+X)/2,(y+Y)/2).rotate(Math.atan2(Y-y,X-x)*180/PI)
 let outline=new Path2D()
 for(let part of [tail,...legs.map(l=>l.sh),body])outline.addPath(part)
 outline.addPath(head,faceMat)
 for(let cm of ears)outline.addPath(ear,faceMat.multiply(cm))
 return {tail,tip,ring,head,faceMat,ears,legs,body,torsoFrame,outline}
}
const geometry=poses.map(makeGeometry)
// 局部花色采用头部、躯干、爪子各自的局部坐标。所有路径都受轮廓约束。
const detailShapes={
 forehead:new Path2D('M-.1 -10 C.5 -8.9 2.3 -7.2 3 -6.5 Q3.5 -6 2.9 -5.5 Q1.2 -4.2 .2 -2.4 Q0 -2 -.4 -2.7 C-1 -4 -2.2 -4.8 -3.2 -5.8 Q-3.6 -6.3 -2.9 -6.9 C-2 -7.4 -1.2 -8.5 -.1 -10Z'),
 bridge:new Path2D('M0 -5.7 C1.3 -4.3 .9 .7 1.9 2.9 C2.7 4.7 6.5 5.9 6.9 8.2 C7.4 10.7 3.1 11.4 .2 10.1 C-3.4 11.8 -7.4 10.5 -6.9 8.3 C-6.6 6.3 -3.2 5 -2.2 3.2 C-1.1 1.4 -1.4 -3.9 0 -5.7Z'),
 chin:new Path2D('M-9 12 Q-8.3 9.7 -6.8 8.8 C-4.4 7.6 -2.1 8.4 0 8.5 C3 8.7 5.8 7.4 7.7 9 Q9.1 10.4 9.1 13.8 L-9 15.1Z'),
 bibStand:new Path2D('M2 -2 C.5 3 3.8 7.4 6 8.6 L5.5 9.9 Q7.8 10 8.6 11.6 L9.4 13 Q12 12 13.7 10.1 L14.3 11.2 C15 8.8 20.8 8.4 21.8 2.6 L25 -7 L5 -7Z'),
 bibSit:new Path2D('M2.1 -6 C-2.5 -1.4 -.1 3.6 1.8 5.4 L1.2 6.6 Q3.2 7.1 4.9 10.3 L5.6 11.9 Q8.5 10.4 10.3 8.1 L11.2 9.1 C12.1 6.8 17.3 4.7 17 -5.8Z'),
 tummy:new Path2D('M-17 14 C-14.7 8.3 -12.8 5.6 -6.6 5.35 C-2 5.2 1 5.5 5 4.1 C10 2.4 13.6 4.9 14.8 10.6 L16 19 H-18Z'),
 sock:new Path2D('M-8 -5 Q-4.4 -7.8 -1.6 -7.2 Q1.9 -6.4 3.5 -7.9 L7.8 -6.6 L8 6 H-8Z')
}
// 双耳是否跟随底毛是一组状态。第一次单独上色时，保留另一只耳朵当时的颜色。
const isEar=key=>key==='el'||key==='er'
const earsFollowBase=sk=>sk.el==null&&sk.er==null
const earColor=(sk,side)=>sk[side]??sk.earBase??sk.base
const detailDefault=sk=>lightness(sk.base)>205?'#895B43':'#FFFCF4'
// 只让启用项参与绘制，停用项保留完整设置。旧模板的爪尖也使用同一个入口。
function activeFeatures(sk){
 return Object.fromEntries(Object.entries(sk.features||{}).filter(([,f])=>f.on))
}
for(const sk of starters){
 if(sk.paw)sk.features={socks:{on:true,color:sk.paw,mask:15,cut:'toe'}}
 delete sk.paw
 sk.marks.forEach((m,i)=>m.key='preset-'+i)
}
detailShapes.toe=new Path2D('M-8 -3.1 Q-3 -4.8 1 -3.7 Q5 -3 8 -4 L8 6 H-8Z')
function drawCat(canvas,skin,index=0,opts={}){
 const main=opts.main,bench=opts.small, w=opts.w||canvas.clientWidth,h=opts.h||canvas.clientHeight
 if(w<1||h<1)return
 const d=Math.max(2,Math.min(devicePixelRatio||1,3))
 if(canvas.width!==Math.round(w*d)||canvas.height!==Math.round(h*d)){canvas.width=Math.round(w*d);canvas.height=Math.round(h*d)}
 const ctx=canvas.getContext('2d'),hits=[],frames={}
 let isRun=index>=3,sitting=index===1
 // Reserve space for the whole tail arc and sticker edge, with one camera per stance.
 let z=opts.zoom||(bench?.84:Math.min((w-4)/(isRun?101:76),(h-4)/(sitting?69:68)))
 let x=w*.5+z*(isRun?12.9:sitting?5.7:2.6), y=h*.5+z*(sitting?4:isRun?-1:0)
 if(opts.featureIcon&&!opts.faceOnly){
   z=Math.min((w-4)/70,(h-1)/(sitting?63:61))
   x=w*.5+z*(sitting?5.7:2.6);y=h*.5+z*(sitting?5.65:.25)
 }
 if(opts.faceOnly){
   z=Math.min((w-3)/34,(h-3)/37.2)
   x=w/2-poses[index].face[4]*z
   y=h/2+(4.65-poses[index].face[5])*z
 }
 ctx.resetTransform();ctx.clearRect(0,0,canvas.width,canvas.height)
 ctx.save();ctx.scale(d,d);ctx.translate(x,y);ctx.scale(z,z)
 ctx.lineJoin='round';ctx.lineCap='round'
 const p=poses[index],g=geometry[index], [a,b,faceY,run]=p.gaze
 const fill=(s,col)=>{ctx.fillStyle=col;ctx.fill(s)}
 function line(s,col,width){ctx.strokeStyle=col;ctx.lineWidth=width;ctx.stroke(s)}
 const hit=(path,kind,i=-1)=>{if(main)hits.push({matrix:ctx.getTransform(),path,kind,i})}
 const transform=m=>ctx.transform(m.a,m.b,m.c,m.d,m.e,m.f)
 let body=skin.base,eye=skin.eye,tail=skin.tail||body,tip=skin.tip||tail
 let tabby=skin.striped??(skin.id===1||skin.id===6),dark=lightness(body)<89
 const stripe=skin.id===6?blend(body,'#261919',.68):blend(body,'#642307',.44)
 const bib=blend(body,cream,.59)
 const details=activeFeatures(skin),tone=details.socks?.color||detailDefault(skin)
 const sockShape=detailShapes[details.socks?.cut==='toe'?'toe':'sock']
 const edge=lightness(tone)>196?'#D6C2A9':blend(tone,'#392722',.16)
 const pale=lightness(tone)>196
 if(!opts.icon){
   for(let j=0;j<5;j++)fill(ell(0,sitting?25:27,26-2*j,5-j/2),'rgba(63,38,23,.040)')
 }
 // A continuous sticker edge around the whole pet. Nothing crosses the internal joints.
 if(!opts.icon){
   let stroke=bench?(lightness(body)>194?'#8F8178':'#FFFDF7'):'#FFFDF8'
   line(g.outline,stroke,bench?3.3:3.1)
   fill(g.outline,stroke)
   if(!bench&&lightness(body)>215)line(g.outline,'#B99B7B',.64)
 }
 if(opts.icon&&!opts.faceOnly&&lightness(body)>215)line(g.outline,'#AC9884',1.5)
 let pin
 function spots(where,clip,frame){
   ctx.save();ctx.clip(clip);transform(frame)
   if(main)frames[where]=ctx.getTransform()
   let chosen
   skin.marks.forEach((m,i)=>{
     if(m.where!==where)return
     const shape=stamp(m)
     fill(shape,m.c);hit(shape,'mark',i)
     if(opts.selected===i||opts.locate===i)chosen=shape
   })
   if(chosen&&opts.locate!=null){
     const m=skin.marks[opts.locate]
     line(chosen,'#fffaf2',1.4)
     line(chosen,'#a44311',.76)
     // 模板的大斑常跨过耳根。把定位点向可见区域收拢，最后绘制以免被头部或眼睛裁掉。
     const t=ctx.getTransform(),target=where==='face'?[0,-3]:[-8,0]
     const inward=m.r>6?.24:0
     pin=new DOMPoint(m.x*(1-inward)+target[0]*inward,m.y*(1-inward)+target[1]*inward).matrixTransform(t)
   }
   if(chosen&&main&&!opts.clean){
     line(chosen,'#FFFAEB',.70)
     ctx.setLineDash([.86,.78]);line(chosen,'#493221',.36);ctx.setLineDash([])
   }
   ctx.restore()
 }
 function fur(col,height=23){
   const f=ctx.createLinearGradient(0,-height*.65,0,height*.55)
   f.addColorStop(0,blend(col,'#FFFAF2',dark?.054:.27))
   f.addColorStop(.68,col)
   f.addColorStop(1,blend(col,'#724e55',dark?.035:.078))
   return f
 }
 if(!opts.faceOnly){
 fill(g.tail,tail);hit(g.tail,'tail')
 if(tabby)fill(g.ring,stripe)
 fill(g.tip,tip);hit(g.tip,'tip')
 for(const [legIndex,{sh,toe,far}] of g.legs.entries()){
   const pct=dark?.04+.18*far:.065+.19*far
   const leg=blend(body,dark?'#000006':'#452F37',pct)
   const sock=details.socks?.mask&(1<<legIndex)
   // 四肢由许多圆角段重叠组成。先画外缘，再用整条腿盖掉内部接缝。
   if(sock&&pale){
     const [sx,sy]=poses[index].legs[legIndex].toe
     ctx.save();ctx.translate(sx,sy);ctx.clip(sockShape);ctx.translate(-sx,-sy)
     line(sh,opts.icon?'#9F8771':edge,opts.icon?1.78:.45);ctx.restore()
   }
   fill(sh,leg);hit(sh,'paw',legIndex)
   if(sock){
     ctx.save();ctx.clip(sh)
     const [sx,sy]=poses[index].legs[legIndex].toe
     ctx.translate(sx,sy)
     const cuff=blend(tone,'#66535b',.025+.14*far)
     fill(sockShape,cuff)
     ctx.restore()
   }
 }
 fill(g.body,fur(body));hit(g.body,'base')
 if(tabby){
   ctx.save();ctx.clip(g.body);transform(g.torsoFrame)
   fill(ell(0,12,21,6.7),bib)
   for(let X of (skin.detail?[-12,-7.6,-3.2,1.2,5.6]:[-10,2])){ctx.save();ctx.translate(X,-12);if(skin.detail)ctx.scale(.72,1)
     fill(new Path2D('M-2 -3 L2 -3 Q4 8 2 10 Q-1 8 -2 -3'),stripe);ctx.restore()}
   ctx.restore()
 }
 // 模板与新增花斑使用同一组可编辑路径，固定特征始终在其上。
 spots('body',g.body,g.torsoFrame)
 if(details.belly||details.chest){
   ctx.save();ctx.clip(g.body)
   if(details.belly){
     ctx.save();transform(g.torsoFrame)
     fill(detailShapes.tummy,blend(details.belly.color,'#685557',.09));hit(detailShapes.tummy,'feature','belly')
     ctx.restore()
   }
   if(details.chest){
     const tone=details.chest.color
     const bibShape=sitting?detailShapes.bibSit:detailShapes.bibStand
     if(details.chest.compact){
       const x=sitting?8:12,y=sitting?3:6
       ctx.translate(x,y);ctx.scale(.54,.63);ctx.translate(-x,-y)
     }
     const shade=ctx.createLinearGradient(0,sitting?-1:3,0,sitting?12:14)
     shade.addColorStop(0,blend(tone,'#73584c',.12));shade.addColorStop(.48,tone)
     shade.addColorStop(1,blend(tone,'#756251',.035));fill(bibShape,shade);hit(bibShape,'feature','chest')
   }
   ctx.restore()
 }
 }
 ctx.save();transform(g.faceMat)
 for(let j=0;j<2;j++){
   ctx.save();transform(g.ears[j])
   let k=j?'er':'el',outer=earColor(skin,k)
   fill(ear,outer);hit(ear,k)
   ctx.globalAlpha=Math.max(.55,.4*b+.55)
   fill(hair,blend(outer,'#F39E98',lightness(outer)<65?.30:.80));ctx.restore()
 }
 fill(g.head,fur(body));hit(g.head,'base')
 if(tabby){
   ctx.save();ctx.clip(g.head)
   for(const j of (skin.detail?[-2,-1,0,1,2]:[-1,0,1])){
     ctx.save();ctx.translate((skin.detail?3.4:5)*j+3*a,-13);ctx.rotate(.13*j)
     ctx.scale(skin.detail?.6:1,j===0?1:.83);fill(new Path2D('M-1.83 -3 L1.83 -3 Q1.63 8.5 0 8.7 Q-1.63 8.5 -1.83 -3'),stripe)
     ctx.restore()
   }
   ctx.restore()
 }
 if(tabby){
   ctx.save();ctx.clip(g.head)
   fill(ell(a*9,faceY+6.1,8.15,4.4),bib)
   if(skin.id===6||skin.detail){
     for(const dir of [-1,1])for(const y of [-1,2]){
       ctx.save();ctx.scale(dir,1);ctx.translate(10.8,y);ctx.rotate(-.25)
       fill(new Path2D('M-1 0 Q4 -2 7 -1 L7 1 Q2 2 -1 0'),stripe);ctx.restore()
     }
   }
   ctx.restore()
 }
 if(skin.id===7){
   ctx.save();ctx.clip(g.head);ctx.translate(5.3*a,2)
   const f=ctx.createRadialGradient(0,2,4,0,2,15)
   f.addColorStop(0,skin.point||'#5B413B');f.addColorStop(.58,skin.point?blend(skin.point,body,.22):'#7E6058');f.addColorStop(1,body+'00')
   fill(ell(0,1,16,15),f);ctx.restore()
 }
 // Face marks are below eyes, nose, whiskers. Foreshortening is tied to the head pose.
 const faceFrame=new DOMMatrix().translate(5.3*a,0).scale(.65+.35*b,1)
 spots('face',g.head,faceFrame)
 if(details.forehead||details.bridge||details.chin){
   ctx.save();ctx.clip(g.head)
   ctx.translate(10.1*a,0);ctx.scale(.5+.5*b,1)
   if(details.forehead){
     ctx.save()
     if(details.bridge){ctx.translate(0,-5.21);ctx.scale(.76,.62)}
     fill(detailShapes.forehead,details.forehead.color);hit(detailShapes.forehead,'feature','forehead');ctx.restore()
   }
   for(const key of ['bridge','chin'])if(details[key]){
     fill(detailShapes[key],details[key].color);hit(detailShapes[key],'feature',key)
   }
   ctx.restore()
 }
 line(bodyLine,(details.chin?lightness(details.chin.color)>170:!dark)?'#8B635960':'#40384399',.53)
 ctx.save();ctx.clip(g.head);ctx.translate(0,faceY)
 for(let dir of [-1,1]){
   let eyeX=dir*6.4*b+(8.4+2.2*a*a)*a, f=b*.89-dir*a*.46
   let width=7.9*(.56+.44*ease((f+.1)*1.05)),visible=ease((f+.15)*2.3)
   if(visible<.04)continue
   ctx.save();ctx.translate(eyeX,0);ctx.globalAlpha=visible
   hit(ell(0,0,width/2+.2,4.25),'eye')
   if(opts.blink>.88){
     const closed=new Path2D('M-2.7 .3 Q0 2.2 2.7 .3')
     line(closed,'#FFDB97',1.35);line(closed,'#4C3429',.86)
   } else {
     if(opts.blink)ctx.scale(1,1-opts.blink*.87)
     const pupil=.60*a+(opts.shift||0)
     fill(ell(0,0,width/2,4.15),'#77482F')
     fill(ell(0,.24,(width-.5)/2,3.82),eye)
     fill(ell(pupil,.32*b,width*.32,3.38),pupilInk)
     fill(ell(-1.04+pupil,-1.96,.82),'#FFFFFF')
   }
   ctx.restore()
 }
 ctx.translate(11.9*a,0)
 fill(new Path2D('M-1.65 3.9 L1.65 3.9 L0 5.5 Z'),dark?'#A4797A':'#A65854')
 for(let dir of [-1,1])for(let i=0;i<2;i++){
   line(new Path2D('M'+dir*7+' '+(4.45+i*1.4)+'L'+dir*13.7+' '+(3.5+i*3.4)),dark?'#B8A9A36E':'#5637287B',.44)
 }
 ctx.restore();ctx.restore();ctx.restore()
 if(pin){
   const radius=cap(Math.min(w,h)*.058,2,3.2)*d
   fill(ell(pin.x,pin.y,radius+1.05*d),'#fffefa')
   fill(ell(pin.x,pin.y,radius),'#d75516')
 }
 if(main){
   function local(x,y,m){return new DOMPoint(x*d,y*d).matrixTransform(m.inverse())}
   return {hits,frames,local,find(x,y){
     for(let i=hits.length-1;i>=0;i--){
       let obj=hits[i],q=local(x,y,obj.matrix)
       if(!ctx.isPointInPath(obj.path,q.x,q.y))continue
       if(obj.kind==='mark'||obj.kind==='feature'){
         let target=hits.slice(0,i).reverse().find(h=>h.kind==='base')
         if(!target)continue
         let q2=local(x,y,target.matrix)
         if(!ctx.isPointInPath(target.path,q2.x,q2.y))continue
       }
       return obj
     }
   }}
 }
}
