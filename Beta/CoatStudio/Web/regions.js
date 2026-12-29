// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// 颜色面积之外再检查连续性。散碎反光、暖色阴影和真正的双色斑需要不同证据。
function colorFields(s){
  const {w,h,field,hair,mid,pct,ratio}=s
  function islands(predicate,pixels=hair){
    const todo=new Uint8Array(field.length),out=[]
    for(const p of pixels)if(predicate(p))todo[p.i]=1
    for(const p of pixels){
      if(!todo[p.i])continue
      const stack=[p.i]
      todo[p.i]=0
      let n=0,x=0,y=0,r=0,g=0,b=0,border=0,minX=w,minY=h,maxX=0,maxY=0
      while(stack.length){
        const i=stack.pop(),u=field[i]
        n++;x+=u.x;y+=u.y;r+=u.r;g+=u.g;b+=u.b
        minX=Math.min(minX,u.x);minY=Math.min(minY,u.y);maxX=Math.max(maxX,u.x);maxY=Math.max(maxY,u.y)
        if(u.x<5||u.x>w-5||u.y<5||u.y>h-5)border++
        for(const j of [i+1,i-1,i-w,i+w])if(todo[j]){todo[j]=0;stack.push(j)}
      }
      if(n>=5)out.push({n,share:n/pixels.length,x:x/n,y:y/n,r:r/n,g:g/n,b:b/n,border:border/n,width:maxX-minX+1,height:maxY-minY+1})
    }
    return out.sort((l,r)=>r.n-l.n)
  }
  const oranges=islands(s.orange),o=oranges[0]
  const white=islands(p=>s.neutral(p)&&p.l>Math.max(151,mid+33)&&!(p.b-p.g>15&&p.r-p.g>8))
  const primary=white[0]
  const clearWhite=white.filter(p=>p.share>.005&&p.g>173&&Math.min(p.r,p.b)>155)
  const clips=ratio(hair,p=>Math.min(p.r,p.g,p.b)>241)
  const amberCast=clips>.085&&o&&o.share>.16&&o.g-o.b>1.32*(o.r-o.g)
  const uniform=ratio(hair,p=>p.l<68&&p.r-p.b<20&&p.span<36)
  const reachesFrame=o&&o.border>.018&&o.r>169&&o.r-o.g>1.18*(o.g-o.b)
  // 近照若没有稳定的姿势点，仅在两个蓝色眼区成对、下方同时有粉鼻时采纳蓝眼。
  let paired=false
  if(!s.face&&mid>150){
    const blue=islands(p=>p.b-p.r>34&&p.g-p.r>16&&p.b>94&&p.b>=p.g,s.all)
    const pink=islands(p=>p.r-p.g>25&&p.r-p.b>17&&p.r>125,s.all)
    for(const l of blue.slice(0,6))for(const r of blue.slice(0,6)){
      const dx=r.x-l.x
      if(dx<w*.13||dx>w*.68||Math.abs(l.y-r.y)>dx*.3)continue
      if(Math.min(l.share,r.share)<.00065||Math.max(l.n,r.n)>Math.min(l.n,r.n)*5)continue
      if(pink.some(p=>Math.abs(p.x-(l.x+r.x)*.5)<dx*.33&&p.y>l.y+dx*.19&&p.y<l.y+dx*1.16))paired=true
    }
  }
  return {white,primary,clearWhite,amberCast,oranges,uniform,reachesFrame,paired}
}
