// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// 归一化到照片平面。没有合格关键点时只分析整片前景，绝不把固定坐标当成眼睛或爪子。
function coatSamples(packet){
  const {w,h,points={},matte}=packet
  const raw=typeof matte==='string'?Uint8Array.from(atob(matte),c=>c.charCodeAt(0)):matte
  const limit=(v,l,r)=>Math.max(l,Math.min(r,v))
  const section=(a,f)=>a[Math.max(0,Math.min(a.length-1,Math.floor(a.length*f)))]||0
  const values=(list,fn)=>list.map(fn).sort((a,b)=>a-b)
  const pct=(list,fn,q=.5)=>section(values(list,fn),q)
  const ratio=(list,fn)=>list.reduce((a,x)=>a+(fn(x)?1:0),0)/Math.max(1,list.length)
  const joint=(k,conf=.52)=>points[k]?.[2]>=conf?{x:points[k][0]*w,y:points[k][1]*h}:null
  let [left,right]=[joint('left_eye',.6),joint('right_eye',.6)].filter(Boolean).sort((a,b)=>a.x-b.x)
  const nose=joint('nose',.53)
  const d=right?Math.hypot(right.x-left.x,right.y-left.y):0
  const ux=d?(right.x-left.x)/d:1,uy=d?(right.y-left.y)/d:0
  const mx=d?(left.x+right.x)/2:0,my=d?(left.y+right.y)/2:0
  const local=(x,y)=>[((x-mx)*ux+(y-my)*uy)/d,((y-my)*ux-(x-mx)*uy)/d]
  const [nx,ny]=nose&&d?local(nose.x,nose.y):[0,.52]
  const face=!!d&&d>=9&&d<Math.max(w,h)*.55&&Math.abs(nx)<.74&&ny>.12&&ny<1.15
  const field=new Array(w*h),all=[],hair=[],eyes=[[],[]]
  for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++){
    const i=y*w+x,p=i*4
    if(raw[p+3]<208||Math.min(raw[p-1],raw[p+7],raw[p-4*w+3],raw[p+4*w+3])<118)continue
    const r=raw[p],g=raw[p+1],b=raw[p+2],l=(299*r+587*g+114*b)/1000
    const span=Math.max(r,g,b)-Math.min(r,g,b)
    const [u,v]=face?local(x,y):[12,12]
    const s={i,x,y,r,g,b,l,u,v,span}
    field[i]=s;all.push(s)
    const eye=Math.hypot(Math.abs(u)-.5,v)
    if(face&&eye<.18)eyes[u<0?0:1].push(s)
    if(face&&(eye<.22||Math.hypot(u-nx,v-ny)<.12))continue
    // 去掉项圈、草地和亮蓝物体带来的强烈偏色，低饱和的暖光仍保留供判断。
    if(r-g>38&&b-g>13 || b-r>64 || g-r>23&&g-b>21 || g-b>66&&r-g<2)continue
    hair.push(s)
  }
  if(hair.length<300)return null
  const sorted=values(hair,p=>p.l), q=f=>section(sorted,f), mid=q(.50), hi=q(.94), lo=q(.09)
  const paleAt=limit(hi*.78,98,183),darkAt=limit(hi*.34,40,77)
  const neutral=s=>s.span<Math.max(25,s.l*.215)&&s.r-s.b<Math.max(21,s.l*.175)
  const pale=s=>s.l>paleAt&&neutral(s)
  const black=s=>s.l<darkAt
  const orange=s=>s.l>Math.max(34,hi*.20)&&s.r-s.g>Math.max(14,s.l*.116)&&s.g-s.b>6&&s.r-s.b>Math.max(33,s.l*.28)
  const soft=s=>s.r-s.g>9&&s.g-s.b>2&&s.r-s.b>Math.max(23,s.l*.18)&&s.l>42
  const warm=s=>orange(s)&&s.r-s.b>Math.max(45,s.l*.38)
  const region=(x,y,a,b)=>face?hair.filter(s=>s.u>=x&&s.u<=a&&s.v>=y&&s.v<=b):[]
  const near=(pt,r)=>pt?hair.filter(s=>(s.x-pt.x)**2+(s.y-pt.y)**2<r*r):[]
  const body=hair.filter(s=>!face||Math.hypot(s.u,s.v) >1.21)
  const front=region(-.94,-.74,.94,.68)
  const chest=region(nx*.43-.59,.92,nx*.43+.59,2.25)
  const chin=region(nx-.42,ny+.12,nx+.42,ny+.50)
  const bridge=region(nx*.48-.18,-.22,nx*.48+.18,ny+.09)
  const forehead=region(-.17,-.79,.17,-.30)
  const cheeks=[region(-1.1,-.75,-.16,.50),region(.16,-.75,1.1,.50)]
  const fur=body.length>hair.length*.15?body:hair
  // 取三种尺度上反复出现的深浅交替，减少把单条阴影或白胸边缘识别成虎斑的机会。
  let count=0,energy=0,bands=0,grains=0
  for(const s of fur){
    if(s.x<10||s.y<10||s.x>=w-10||s.y>=h-10)continue
    const dirs=[1,w,w+1,w-1]
    let peak=0,fine=0,valid=false
    for(const step of dirs){
      const v=field[s.i-step],a=field[s.i+step],m=field[s.i-step*5],n=field[s.i+step*5]
      if(!v||!a||!m||!n)continue
      valid=true
      const diff=Math.min(m.l-s.l,n.l-s.l)
      peak=Math.max(peak,diff)
      fine=Math.max(fine,Math.min(v.l-s.l,a.l-s.l))
    }
    if(valid){count++;if(peak>28)energy++;if(peak>48)bands++;if(fine>22)grains++}
  }
  const stats=list=>({n:list.length,lum:pct(list,p=>p.l),black:ratio(list,black),pale:ratio(list,pale),orange:ratio(list,orange),warm:ratio(list,warm),soft:ratio(list,soft),temp:pct(list,p=>p.r-p.b)})
  const statsAll=stats(hair),bs=stats(fur),fs=stats(front)
  const tex={energy:energy/Math.max(1,count),bands:bands/Math.max(1,count),grain:grains/Math.max(1,count)}
  function eyeHue(){
    if(!face||d<11)return null
    const coolCast=pct(front,s=>s.b-s.r,.7)
    const votes=eyes.map(samples=>{
      const a=samples.filter(s=>s.l>39&&s.l<224&&s.span>=12&&s.span>s.l*.085)
      const blue=statsAll.temp< -25?0:a.filter(s=>s.b-s.r>Math.max(18,coolCast+14)&&s.b-s.g>2&&s.g-s.r>3).length
      const green=a.filter(s=>s.g-s.b>7&&s.g-s.r>-6).length
      const gold=a.filter(s=>s.r>=s.g+5&&s.g>s.b+7).length
      const total=Math.max(1,samples.length)
      return [blue,green,gold].map(n=>n>=2?n/total:0)
    })
    const options=['blue','green','gold'].map((k,i)=>({k,p:Math.min(votes[0][i],votes[1][i])})).sort((a,b)=>b.p-a.p)
    return options[0].p>.095?options[0].k:null
  }
  return {hair,all,w,h,field,region,face,d,near,joint,eyes:eyeHue(),fur,front,bridge,chest,chin,cheeks,forehead,
    mx,my,ux,uy,nx,ny,lo,hi,mid,black,pale,orange,warm,soft,neutral,ratio,pct,q,stats,statsAll,bs,fs,tex,limit}
}
