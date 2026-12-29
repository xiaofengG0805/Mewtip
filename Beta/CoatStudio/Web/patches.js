// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// 把实际前景中相连的深色/橘色/白色斑块压缩成可编辑色块。不可见的一侧不做对称复制。
function coatIslands(s,base,colors,mixed){
  const {w,h,fur,limit,face,mx,pct}=s
  const size=Math.max(3,Math.round(Math.sqrt(fur.length/440)))
  const width=Math.ceil(w/size),height=Math.ceil(h/size)
  const cells=Array.from({length:width*height},()=>({total:0,ink:0,ginger:0,white:0,x:0,y:0}))
  const dark=base===colors.ink
  const sample=fur.filter(p=>!face||Math.hypot(p.u,p.v)>1.33)
  if(sample.length<150)return []
  for(const p of sample){
    const c=cells[Math.floor(p.y/size)*width+Math.floor(p.x/size)]
    c.total++;c.x+=p.x;c.y+=p.y
    if(mixed&&s.orange(p)){c.ginger++;continue}
    if(s.black(p))c.ink++
    const bib=face&&p.v>.74&&p.v<2.46&&Math.abs(p.u-s.nx*.35)<.88
    if(!bib&&s.pale(p))c.white++
  }
  const x0=pct(sample,c=>c.x,.02),x1=pct(sample,c=>c.x,.98)
  const y0=pct(sample,c=>c.y,.04),y1=pct(sample,c=>c.y,.95)
  const turned=face&&mx<(x0+x1)*.5
  const supported=dark?['white']:['ink']
  if(mixed)supported.push('ginger')
  const patches=[]
  for(const key of supported){
    const use=cells.map(c=>c.total>=size*size*.32&&c[key]/c.total>(key==='white'?.56:key==='ginger'?.27:.43))
    for(let i=0;i<cells.length;i++){
      if(!use[i])continue
      const queue=[i];use[i]=false
      let x=0,y=0,weight=0
      while(queue.length){
        const n=queue.pop(),c=cells[n]
        x+=c.x*c[key]/c.total;y+=c.y*c[key]/c.total;weight+=c[key]
        for(const q of [n-1,n+1,n-width,n+width]){
          if(use[q]&&Math.abs(n%width-q%width)<=1){use[q]=false;queue.push(q)}
        }
      }
      const fraction=weight/sample.length
      if(fraction<(key==='ginger'?.009:.035))continue
      let u=limit((x/weight-x0)/Math.max(1,x1-x0),0,1)
      const v=limit((y/weight-y0)/Math.max(1,y1-y0),0,1)
      if(turned)u=1-u
      // 白胸、袜子由单独的局部规则负责。
      if(key==='white'&&(v>.69||u>.63&&v>.26||fraction<.095&&face))continue
      const r=limit(2.6+Math.sqrt(fraction)*13,2.7,11.6)
      patches.push({x:-14+u*17,y:-8+v*13,r,color:colors[key],fraction,shape:fraction>.07?'cloud':'puff'})
    }
  }
  patches.sort((a,b)=>b.fraction-a.fraction)
  const accepted=[]
  for(const p of patches){
    // 同色碎片靠得太近就合并。头部会遮住躯干右上角，将中心放在两种姿势都能看到的位置。
    const match=accepted.find(q=>p.color===q.color&&Math.hypot(q.x-p.x,q.y-p.y)<(p.r+q.r)*.81)
    if(match){
      const scale=p.fraction/(p.fraction+match.fraction)
      match.x+=(p.x-match.x)*scale
      match.y+=(p.y-match.y)*scale
      match.r=limit(Math.hypot(match.r,.65*p.r),2.7,10.2)
      match.fraction+=p.fraction
    } else accepted.push(p)
  }
  const placed=[]
  for(const p of accepted){
    p.y=limit(p.y,-6.9,4.6)
    p.x=limit(p.x,-13,p.y<0?-3:0)
    let best=Infinity,chosen
    for(let x=-13;x<=0;x++)for(let y=-7;y<=5;y++){
      if(x>-3&&y<0)continue
      const overlap=placed.reduce((v,q)=>v+Math.max(0,(q.r+p.r)*(q.color===p.color?1.12:.67)-Math.hypot(x-q.x,y-q.y))**2,0)
      const score=Math.hypot(x-p.x,y-p.y)+overlap*.94
      if(score<best){best=score;chosen={x,y}}
    }
    Object.assign(p,chosen)
    for(const q of placed){
      if(q.color===p.color)p.r=Math.min(p.r,Math.hypot(q.x-p.x,q.y-p.y)-q.r-1)
    }
    if(p.r>=2.6)placed.push(p)
  }
  return placed
}
