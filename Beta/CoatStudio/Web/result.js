// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// 与现有手动选择器分开。换花色是一个主动触发的纠错步骤。
function isResult(){
  return !!draft()?.image&&screen().page==='pick'
}
function currentLabel(){
  const sk=displayed()
  return skinName(sk)
}
function furDots(sk){
  const accents=Object.values(activeFeatures(sk)).map(f=>f.color)
  const colors=[sk.base,...accents,sk.marks[0]?.c, sk.marks.find(m=>m.c!==sk.marks[0]?.c)?.c,
    (sk.striped??(sk.id===1||sk.id===6))?blend(sk.base,'#652e1c',.5):null,earColor(sk,'el'),earColor(sk,'er'),sk.tail,sk.tip,sk.eye]
  // 三颗色点优先表示三种实际花色，避免暖白胸口挤掉深色斑。
  const shown=[]
  for(const c of colors.filter(Boolean)){
    if(shown.some(v=>Math.hypot(...RGB(c).map((x,i)=>x-RGB(v)[i]))<42))continue
    shown.push(c)
    if(shown.length===3)break
  }
  return `<span class="tones" aria-hidden="true">${shown.map(c=>`<i style="--tone:${c}"></i>`).join('')}</span>`
}
function photoResult(){
  const d=draft(),sk=edit().skin
  const swap=btn('choose',icon('photo',16)+(changed(d)?'换参考照':'换照片'),'small soft')
  const enlarge=btn('enlarge','<img alt="参考照片" draggable="false"><span>'+icon('zoom',18)+'</span>','portrait',titled('查看原图'))
  if(d.unresolved){
    panel.innerHTML=title('没看清花色',swap)+`<div class="mainArea">${enlarge}</div><div class="resultNote">${reasons[d.image.reason]||'可以保留这张照片，自己选个接近的花色。'}</div><div class="foot">${btn('fix','选个花色'+icon('next',16),'btn accent')}</div>`
  }else{
    const hint=d.corrected||d.fromSaved?'':'<small>'+(d.image.basic?'网页估色':d.image.confidence==='limited'?'仅供参考':'本机识别')+'</small>'
    panel.innerHTML=title('像你家的猫吗？',swap)+`<div class="mainArea">${enlarge}</div>
      <div class="resultRow"><div class="coatLabel" data-match="${sk.id}">${furDots(sk)}<span>${currentLabel()}</span>${hint}</div>
      ${btn('fix','换花色'+icon('next',15),'plain',titled('换花色'))}</div>
      <div class="foot">${btn('adjust',icon('sliders',17)+'微调细节','btn')}${finish()}</div>`
  }
  const photo=panel.querySelector('.portrait img')
  photo.src=d.image.src
  const bg=photo.cloneNode()
  bg.className='ambient';bg.alt='';photo.before(bg)
}
function correction(){
  const d=draft()
  panel.innerHTML=title(d.unresolved?'选个基础花色':'换个花色')+
    cards([0,4,3,1,2,5,6,7],d.unresolved?-1:d.id)+
    `<div class="foot correctFoot">${btn('cancelFix','取消','btn')}${!d.unresolved&&d.first!=null&&d.first!==d.id?btn('original',icon('undo',16)+'恢复初选','btn'):''}</div>`
}
function setMatch(id){
  const d=draft()
  d.id=id;d.corrected=true;d.unresolved=false
  d.variants[id]??=series(starters[id])
  back()
}
function photoDraft(image){
  const id=image.estimate
  return Object.assign(branch(id??0,image,image.generated),{first:id,unresolved:id==null,corrected:false})
}
function changed(d){
  return !!d&&(d.corrected||d.fromSaved||Object.values(d.variants).some(v=>v.past.length||v.future.length))
}
function setPhoto(image){
  if(route!=='home'){
    const d=draft()
    if(!d?.image)return
    if(changed(d)){
      d.image=image
      render();message('已换参考照，保留调好的花色')
    }else{
      drafts[screen().flow]=photoDraft(image)
      render()
    }
    return
  }
  const update=()=>{drafts.photo=photoDraft(image);enter('photo')}
  if(changed(drafts.photo))ask('换一张照片开始？','会替换上次的照片草稿。手动捏的那只仍会保留。','换照片',update)
  else update()
}
