// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// 使用绘制器本身的路径校验站、坐，不把图上被头、耳、眼或特征遮住的地方选作默认位置。
const probe=document.createElement('canvas').getContext('2d')
function placementArea(where,current){
  const model={...edit().skin,marks:[]}
  const passes=[0,1].map(idx=>{
    const {hits,frames}=drawCat(document.createElement('canvas'),model,idx,{main:true,w:170,h:170})
    const bases=hits.filter(h=>h.kind==='base')
    const shape=bases[where==='body'?0:1]
    const test=h=>{
      const t=h.matrix.inverse().multiply(frames[where])
      return (x,y)=>probe.isPointInPath(h.path,t.a*x+t.c*y+t.e,t.b*x+t.d*y+t.f)
    }
    const within=test(shape)
    const covered=hits.slice(hits.indexOf(shape)+1).map(test)
    return (x,y)=>within(x,y)&&!covered.some(f=>f(x,y))
  })
  const allows=(x,y)=>passes.every(check=>check(x,y))&&(where==='body'||Math.hypot(x,y-4.6)>1.95)
  // 大块模板的中心有时在轮廓外。允许从露出的部分起拖或逐步键移，直到中心进入有效范围。
  if(!current||allows(current.x,current.y))return {allows}
  const step=current.r*.55
  const offsets=[[1,0],[0,1],[-1,0],[0,-1],[.7,.7],[-.7,.7],[.7,-.7],[-.7,-.7]]
  return {allows:(x,y)=>allows(x,y)||offsets.some(([a,b])=>allows(x+a*step,y+b*step))}
}
function placeMark(where,radius,skip=-1){
  const {allows}=placementArea(where)
  const others=edit().skin.marks.filter((u,i)=>i!==skip&&u.where===where)
  const face=where==='face'
  const pool=[]
  const add=(x,y)=>{
    if(!allows(x,y))return
    const margin=Math.min(24,...others.map(m=>Math.hypot(x-m.x,y-m.y)-m.r))
    const distance=Math.hypot(x-(face?-6:-8),y-(face?-7:-2))
    pool.push({x,y,margin,distance})
  }
  for(let x=face?-15:-18;x<=15;x++)for(let y=-12;y<=12;y++)add(x,y)
  const ring=Array.from({length:12},(_,k)=>[Math.cos(k*TAU/12),Math.sin(k*TAU/12)])
  let best,score=-Infinity
  const min=Math.min(radius,1.65)
  for(let r=radius;;r=Math.max(min,+(r-.35).toFixed(2))){
    for(const {x,y,margin,distance} of pool){
      const full=margin>r+.14
      const outside=ring.filter(([a,b])=>!allows(x+a*r*.94,y+b*r*.94)).length
      const value=(full?120:Math.min(0,margin-r)*12)-outside*10+r*5+Math.min(1.8,margin-r)-distance*.07
      if(value>score){score=value;best={x,y,r}}
    }
    if(score>=120+r*5||r===min)break
  }
  return best
}
let nextMark=0
function addSpot(shape){
  const sk=edit().skin
  if(sk.marks.length>=markLimit)return
  const placed=placeMark(site,site==='face'?3.25:4.25)
  if(!placed){message('这里没有空位了，试试另一处');return}
  const {x,y,r}=placed
  const color=lightness(sk.base)<135?'#FFFEFB':'#614845'
  if(small){small=false;previewTools()}
  spot=sk.marks.length;adding=false
  change(s=>s.marks.push({...mark(site,x,y,r,color,shape),key:'drawn-'+(++nextMark)}))
}
const placeOf=({x,y,r})=>({x,y,r})
function pickSite(where){
  if(adding){site=where;body();return}
  const m=activeSpot()
  if(!m||m.where===where)return
  const target=m.positions?.[where]||placeMark(where,Math.min(m.r,where==='face'?3.25:4.25),spot)
  if(!target){message('这里没有空位了，试试另一处');return}
  change(()=>{
    m.positions??={}
    m.positions[m.where]=placeOf(m)
    Object.assign(m,target,{where})
  })
}
function openMarks(){
  mode='marks';pickFeet=false;locked=false;hoverKey=''
  adding=!edit().skin.marks.length
  if(adding)site='body'
  body()
}
function historyStep(backwards){
  const d=edit(),id=activeSpot()?.key
  const [from,to]=backwards?[d.past,d.future]:[d.future,d.past]
  if(!from.length)return
  const keys=new Set(d.skin.marks.map(m=>m.key))
  to.push(d.skin);d.skin=from.pop()
  const restored=d.skin.marks.length===keys.size+1?d.skin.marks.find(m=>!keys.has(m.key)):null
  const found=d.skin.marks.findIndex(m=>m.key===(restored?.key??id))
  spot=found<0?cap(spot,0,Math.max(0,d.skin.marks.length-1)):found
  body()
}
