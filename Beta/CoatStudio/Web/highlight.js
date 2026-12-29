// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// 只在独立的覆盖层画选区，不把选区写入预览图和花色。
// 蒙版按实际绘制顺序合成，耳根藏在头后，爪子限制在脚掌。
const guide=$('#guide'),mask=document.createElement('canvas')
const tmp=document.createElement('canvas'),core=document.createElement('canvas'),glaze=guide.getContext('2d')
let previewSpot=null,hoverKey='',locked=true,beforeView=false,renderedKey=''
function regionMask(key){
  const {hits}=geometryView,sk=edit().skin
  mask.width=canvas.width;mask.height=canvas.height
  const q=mask.getContext('2d')
  let parent
  const paws=activeFeatures(sk).socks
  for(const hit of hits){
    const {kind,path,matrix}=hit
    if(kind==='base')parent=hit
    if(kind==='eye'&&key==='base')continue
    q.save()
    if((kind==='feature'||kind==='mark')&&parent){
      q.setTransform(parent.matrix);q.clip(parent.path)
    }
    q.setTransform(matrix)
    let include=kind===key
    if(kind==='feature')include=key===hit.i
    if(key==='base'){
      include=kind==='base'||kind==='paw'||(isEar(kind)&&earsFollowBase(sk))||(kind==='tail'&&!sk.tail)||(kind==='tip'&&!sk.tip&&!sk.tail)
    }
    if(kind==='tip'&&key==='tail'&&!sk.tip)include=true
    q.globalCompositeOperation=include?'source-over':'destination-out'
    q.fill(path)
    if(kind==='paw'&&paws&&(paws.mask&(1<<hit.i))&&(key==='socks'||key==='base')){
      q.clip(path)
      q.translate(...poses[pose].legs[hit.i].toe)
      q.globalCompositeOperation=key==='socks'?'source-over':'destination-out'
      q.fill(paws.cut==='toe'?detailShapes.toe:detailShapes.sock)
    }
    q.restore()
  }
}
function highlight(){
  const canGuide=screen().page==='edit'&&!small&&!beforeView
  const key=!canGuide?'':hoverKey||(mode==='color'&&locked?part:'')
  guide.dataset.part=key
  if(!key){
    guide.style.visibility='hidden'
    return
  }
  if(renderedKey===key){guide.style.visibility='visible';return}
  renderedKey=key
  if(key.startsWith('foot')){
    // 远侧的脚掌有时只露出少许，在脚掌位置画两段短弧。只绘入辅助画布。
    const i=Number(key.slice(4))
    const m=geometryView.hits.find(h=>h.kind==='paw'&&h.i===i).matrix
    const [x,y]=poses[pose].legs[i].toe
    const point=new DOMPoint(x,y-.8).matrixTransform(m)
    const u=canvas.width/canvas.clientWidth,scale=Math.hypot(m.a,m.b)
    const rx=5.2*scale+1.8*u,ry=4.6*scale+1.8*u
    guide.width=canvas.width;guide.height=canvas.height
    glaze.lineCap='round'
    for(const dir of [0,PI]){
      glaze.beginPath();glaze.ellipse(point.x,point.y,rx,ry,0,dir-1.21,dir+1.21)
      glaze.strokeStyle='#fffefa';glaze.lineWidth=4*u;glaze.stroke()
      glaze.strokeStyle='#c85d21';glaze.lineWidth=1.9*u;glaze.stroke()
    }
    guide.style.visibility='visible'
    return
  }
  regionMask(key)
  guide.width=tmp.width=mask.width
  guide.height=tmp.height=mask.height
  const unit=cap(canvas.clientWidth/335,.66,1.12)*canvas.width/canvas.clientWidth
  const q=tmp.getContext('2d')
  if(key==='eye'){
    // 在双眼外侧轻点四个角，避免出现眼镜状的边线。
    const eyes=geometryView.hits.filter(h=>h.kind==='eye')
    for(const {matrix:m} of eyes){
      const size=5.2*Math.hypot(m.a,m.b)
      const outer=m.e<eyes.at(-1).matrix.e?-1:1
      for(const sign of [-1,1]){
        const px=m.e+outer*size,py=m.f+sign*size
        glaze.beginPath()
        glaze.moveTo(px-outer*size*.53,py)
        glaze.quadraticCurveTo(px,py,px,py-sign*size*.53)
        glaze.lineCap='round'
        glaze.strokeStyle='#fffefa';glaze.lineWidth=3.9*unit;glaze.stroke()
        glaze.strokeStyle='#c65d20';glaze.lineWidth=1.85*unit;glaze.stroke()
      }
    }
    guide.style.visibility='visible'
    return
  }
  // 清理被遮住的腿脚和尾尖接缝处的零碎像素。
  const trim=key==='socks'?1.6:key==='base'?1.6:.45
  core.width=mask.width;core.height=mask.height
  const cc=core.getContext('2d')
  cc.drawImage(mask,0,0);cc.globalCompositeOperation='destination-in'
  for(let i=0;i<8;i++)cc.drawImage(mask,unit*trim*Math.cos(i*TAU/8),unit*trim*Math.sin(i*TAU/8))
  function ring(r,color){
    q.clearRect(0,0,tmp.width,tmp.height)
    q.globalCompositeOperation='source-over'
    const segments=16
    for(let i=0;i<segments;i++){
      const angle=i*TAU/segments
      q.drawImage(core,unit*(r+trim)*Math.cos(angle),unit*(r+trim)*Math.sin(angle))
    }
    q.globalCompositeOperation='source-in';q.fillStyle=color;q.fillRect(0,0,tmp.width,tmp.height)
    glaze.drawImage(tmp,0,0)
  }
  ring(3.65,'#fffffff7');ring(2.65,'#c7591b');ring(.88,'#fff9eb')
  glaze.globalCompositeOperation='destination-out'
  glaze.drawImage(mask,0,0)
  glaze.globalCompositeOperation='source-over'
  guide.style.visibility='visible'
}
function pointAt(key){
  if(hoverKey===key)return
  const old=panel.querySelector('.previewPart')
  old?.classList.remove('previewPart')
  hoverKey=key
  const selector=key.startsWith('foot')?`[data-foot="${key.slice(4)}"]`:featureNames[key]?`[data-feat="${key}"]`:`[data-part="${key}"]`
  if(hoverKey)panel.querySelector(selector)?.classList.add('previewPart')
  highlight()
}
function setPart(key){
  if(!partNames[key])return
  part=key;mode='color';pickFeet=false;hoverKey='';locked=true
  body()
}
panel.addEventListener('pointerover',e=>{
  if(e.pointerType!=='mouse'||screen().page!=='edit')return
  const chip=e.target.closest('[data-index]')
  if(chip&&mode==='marks'&&previewSpot!==Number(chip.dataset.index)){
    previewSpot=Number(chip.dataset.index);paint()
  }
  const foot=e.target.closest('[data-foot]')
  if(foot)return pointAt('foot'+foot.dataset.foot)
  const key=e.target.closest('[data-part]')?.dataset.part
  if(key)pointAt(key)
})
panel.addEventListener('pointerout',e=>{
  if(previewSpot!=null&&!e.relatedTarget?.closest?.('[data-index]')){previewSpot=null;paint()}
  if(e.target.closest('[data-part],[data-foot]')&&!e.relatedTarget?.closest?.('[data-part],[data-foot]'))pointAt('')
})
panel.addEventListener('focusin',e=>{
  if(!e.target.matches(':focus-visible'))return
  if(e.target.dataset.part)pointAt(e.target.dataset.part)
  if(e.target.dataset.foot)pointAt('foot'+e.target.dataset.foot)
})
panel.addEventListener('focusout',e=>{if(e.target.dataset.part||e.target.dataset.foot)pointAt('')})
canvas.addEventListener('pointerleave',()=>pointAt(''))
function showBefore(on){
  if(beforeView===on)return
  beforeView=on
  $('#compare')?.setAttribute('aria-pressed',String(on))
  stage.classList.toggle('before',on)
  paint()
}
const tools=$('#previewTools')
tools.addEventListener('pointerdown',e=>{
  const button=e.target.closest('#compare')
  if(!button||e.button!==0)return
  button.setPointerCapture(e.pointerId);showBefore(true)
})
for(const name of ['pointerup','lostpointercapture','pointercancel'])tools.addEventListener(name,()=>showBefore(false))
for(const name of ['keydown','keyup'])tools.addEventListener(name,e=>{
  if(e.target.id==='compare'&&[' ','Enter'].includes(e.key)){e.preventDefault();showBefore(name==='keydown')}
})
tools.addEventListener('focusout',()=>showBefore(false))
window.addEventListener('blur',()=>showBefore(false))
/* include placement.js */
function markKeys(e){
  if(screen().page!=='edit'||mode!=='marks'||adding||small||beforeView||moving||!activeSpot())return
  if(document.querySelector('dialog[open]')||e.target.matches('input,select,textarea'))return
  const offset={ArrowLeft:[-1,0],ArrowRight:[1,0],ArrowUp:[0,-1],ArrowDown:[0,1]}[e.key]
  if(!offset||e.ctrlKey||e.metaKey||e.altKey)return
  e.preventDefault()
  const m=activeSpot(),step=e.shiftKey?1:.25,x=m.x+offset[0]*step,y=m.y+offset[1]*step
  if(!placementArea(m.where,m).allows(x,y))return
  change(()=>Object.assign(m,{x,y}))
}
document.addEventListener('keydown',markKeys)
