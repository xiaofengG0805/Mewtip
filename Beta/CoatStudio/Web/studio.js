// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

;(() => {
const $=s=>document.querySelector(s), app=$('#app'), panel=$('#panel'), bar=$('#bar'), stage=$('#stage'), canvas=$('#kitty')
const iconPaths={
  zoom:'M17.5 17.5 22 22M19 11a8 8 0 1 1-16 0 8 8 0 1 1 16 0M7.5 11h7m-3.5-3.5v7',
  back:'M20 12H4m7-7-7 7 7 7',next:'m9 5 7 7-7 7',down:'m6 9 6 6 6-6',check:'m5 12 5 5 9-10',
  restart:'M3 4v6h6M3 10A9 9 0 1 1 5 18',close:'M6 6l12 12M18 6 6 18',plus:'M12 5v14M5 12h14',
  lock:'M7 10V7a5 5 0 0 1 10 0v3M6 10h12q2 0 2 2v7q0 2-2 2H6q-2 0-2-2v-7q0-2 2-2Zm6 4v3',
  moon:'M21 13.2A9.1 9.1 0 0 1 10.7 3 9 9 0 1 0 21 13.2Z',
  sun:'M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.4 1.4M17.6 17.6 19 19M5 19l1.4-1.4M17.6 6.4 19 5M17 12a5 5 0 1 0-10 0 5 5 0 0 0 10 0Z',
  photo:'M17 3H6q-3 0-3 3v12q0 3 3 3h12q3 0 3-3v-7M4 17l4-4q1-1 2 0l2 2 3-3q1-1 2 0l4 4M11 8a1.5 1.5 0 1 0-3 0 1.5 1.5 0 0 0 3 0ZM20 3v6m-3-3h6',
  edit:'m4 16-1 5 5-1L21 7l-4-4ZM14 6l4 4',undo:'M4 5v6h6M4 11l4-4a7.6 7.6 0 1 1 0 11',redo:'M20 5v6h-6M20 11l-4-4a7.6 7.6 0 1 0 0 11',
  sliders:'M4 7h9m4 0h3M4 17h3m4 0h9M17 7a2 2 0 1 1-4 0 2 2 0 0 1 4 0ZM11 17a2 2 0 1 1-4 0 2 2 0 0 1 4 0Z',
  delete:'M3 6h18M9 6V3h6m-10 0 1 15h12l1-15m-9 4v7m4-7v7',
  cat:'M4 10 4 3l5 3q3-1 6 0l5-3v7c5 14-21 14-16 0ZM8 12v1m8-1v1m-5 2h2'
}
const icon=(k,size=18,width=1.9)=>`<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"><path d="${iconPaths[k]}"/></svg>`
const brand=`<div class="brand"><svg class="paw" viewBox="0 0 26 24" fill="currentColor" aria-hidden="true"><ellipse cx="4" cy="10" rx="2.6" ry="3.9" transform="rotate(-25 4 10)"/><ellipse cx="10" cy="5.5" rx="2.7" ry="4.1" transform="rotate(-9 10 5.5)"/><ellipse cx="17" cy="5.5" rx="2.7" ry="4.1" transform="rotate(9 17 5.5)"/><ellipse cx="22" cy="11" rx="2.6" ry="3.7" transform="rotate(23 22 11)"/><path d="M6 16Q13 5 20 16C24 22 19 24 16 23Q13 22 10 23C6 24 2 22 6 16"/></svg>Mewtip<span class="beta" title="花色定制测试版，退出后不保存">测试版</span></div>`
const btn=(id,label,cls='',attr='')=>`<button type="button" class="${cls}" data-do="${id}" ${attr}>${label}</button>`
const titled=t=>`title="${t}" aria-label="${t}"`
const press=b=>`aria-pressed="${b}"`
let rootId=0, saved=null, pose=0, night=false, small=false, part='eye', mode='color', spot=0, geometryView, moving, notice, openFileId=0
const same=(a,b)=>JSON.stringify(a)===JSON.stringify(b)
// 每条入口独立保存草稿，每种花色记录各自的细节。
const series=skin=>({skin:clone(skin),past:[],future:[],baseline:clone(skin)})
function branch(id,image=null,drawing=null){return {id,image,variants:{[id]:series(drawing||starters[id])}}}
const drafts={manual:null,photo:null,mine:null}
const routes={
  main:{page:'main'}, home:{page:'home',up:'main',label:'返回主面板'},
  manual:{page:'pick',flow:'manual',up:'home',label:'返回首页',more:'manualEdit'},
  photo:{page:'pick',flow:'photo',up:'home',label:'返回首页',more:'photoEdit'},
  mine:{page:'pick',flow:'mine',up:'main',label:'返回主面板',more:'mineEdit'},
  photoPick:{page:'correct',flow:'photo',up:'photo',label:'返回结果'},
  minePick:{page:'correct',flow:'mine',up:'mine',label:'返回结果'},
  manualEdit:{page:'edit',flow:'manual',up:'manual',label:'返回选色'},
  photoEdit:{page:'edit',flow:'photo',up:'photo',label:'返回结果'},
  mineEdit:{page:'edit',flow:'mine',up:'mine',label:'返回选色'}
}
let route,trail=[],pending,historyAvailable=true
const screen=()=>routes[route]
const draft=()=>drafts[screen().flow]
const edit=()=>draft().variants[draft().id]
const skinName=skin=>skin.base===(skin.originalBase||starters[skin.id].base)?(skin.photoType||coatNames[skin.id]):'自定花色'
const mySkin=()=>rootId==='mine'?saved.skin:starters[rootId]
const displayed=()=>screen().flow?edit().skin:route==='home'?starters[1]:mySkin()
function message(text=''){
  clearTimeout(notice);$('#status').textContent=text
  if(text)notice=setTimeout(()=>message(),2400)
}
// 系统后退、Esc 和左上角共用路线。禁用历史接口时按钮仍工作。
const sessionKey=String(Date.now())+Math.random()
function record(replace=false){
  if(!historyAvailable)return
  const op=replace?'replaceState':'pushState',data={sessionKey,trail:[...trail]}
  try{history[op](data,'','#'+route)}
  catch{try{history[op](data,'')}catch{historyAvailable=false}}
}
function display(path,initial=false){
  rangeStart=colorStart=null
  clearPreview();pickFeet=false;suppressHover=''
  previewSpot=null;hoverKey='';locked=true;adding=false;site='body';renderedKey='';beforeView=false;stage.classList.remove('before')
  clearTimeout(pending);pending=null;openFileId++;endScan()
  for(const el of document.querySelectorAll('dialog[open]'))el.close()
  message()
  const end=path.at(-1),flow=routes[end]?.flow
  if(!routes[end]||(flow&&!drafts[flow]))path=[flow==='mine'?'main':'home']
  if(routes[end]?.page==='edit'&&drafts[flow]?.unresolved)path=path.slice(0,-1)
  trail=[...path];route=trail.at(-1)
  if(route!==end)record(true)
  if(screen().page==='edit'){edit().baseline=clone(edit().skin);mode='color';part='eye';featureKey='forehead';spot=0}
  app.dataset.page=screen().page;moving=null
  render()
  if(!initial)$('#heading').focus({preventScroll:true})
  window.scrollTo(0,0)
}
function enter(next){if(!pending){display([...trail,next]);record()}}
function root(next){display([next]);record(true)}
function back(){
  const dest=screen().up
  if(!dest||pending)return
  if(!historyAvailable||history.state?.sessionKey!==sessionKey||trail.at(-2)!==dest){root(dest);return}
  const path=trail.slice(0,-1)
  pending=setTimeout(()=>{display(path);record(true)},220)
  try{history.back()}catch{display(path);record(true)}
}
// 结束时退回定制入口之前再写新页，防止后退连续出现同一页或重新打开旧草稿。
let afterTravel
function leaveFlow(to,commit){
  const parent=to==='main'?'home':'main'
  const i=Math.max(0,trail.lastIndexOf(parent))
  const fallback=()=>{
    afterTravel=null
    commit()
    root(to)
    if(to==='main')message('已选用「我的猫」')
  }
  if(!historyAvailable||history.state?.sessionKey!==sessionKey||trail.length<2){fallback();return}
  afterTravel=()=>{
    afterTravel=null
    commit()
    const push=trail[i]!==to
    display(push&&to==='home'?['main','home']:[to])
    record(!push)
    if(to==='main')message('已选用「我的猫」')
  }
  pending=setTimeout(fallback,320)
  try{history.go(i-trail.length+1)}catch{fallback()}
}
window.addEventListener('popstate',e=>{
  if(e.state?.sessionKey!==sessionKey)return
  if(afterTravel){afterTravel();return}
  const overlay=document.querySelector('dialog[open]')
  if(overlay){
    overlay.close()
    record()
    return
  }
  display(e.state.trail)
})
document.addEventListener('keydown',e=>{
  if(e.key==='Escape'&&!e.repeat&&!document.querySelector('dialog[open]')&&!e.defaultPrevented){e.preventDefault();back()}
})
function header(){
  const s=screen()
  const label=route==='mineEdit'&&draft()?.image?'返回结果':s.label
  bar.innerHTML=(s.up?btn('back',icon('back',17,2.3)+label,'back','aria-keyshortcuts="Escape"'):'')+brand+
    (s.flow?btn('restart',icon('restart',16)+'重新定制','utility',`title="清除当前草稿，回到定制首页"`):
    route==='home'?`<span class="private">${icon('lock',15)}仅在本机处理</span>`:'')
}
function previewTools(){
  stage.classList.toggle('dark',night);stage.dataset.zoom=small?'small':'normal'
  $('#previewTools').innerHTML=`<div class="toggle" role="group" aria-label="预览姿势">${btn('stand','站立','',press(!pose))}${btn('sit','坐下','',press(!!pose))}</div>`+
    btn('scale','1:1','tool',`${press(small)} ${titled(small?'放大预览':'预览桌面大小')}`)+
    btn('night',icon(night?'sun':'moon',17,2),'tool',`${press(night)} ${titled(night?'浅色背景':'深色背景')}`)+
    (screen().page==='edit'?btn('compare','<svg width="18" height="18" viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M9 4H5Q3 4 3 6V18Q3 20 5 20H9M15 4H19Q21 4 21 6V18Q21 20 19 20H15M12 2V22"/><path d="M15 8H18V16H15" fill="currentColor" stroke="none"/></svg>','tool','id="compare" aria-pressed="false" '+titled('按住看微调前')):'')
}
function reference(){
  const src=isResult()?null:draft()?.image?.src
  const waiting=!!draft()?.unresolved&&(isResult()||screen().page==='correct')
  stage.classList.toggle('waiting',waiting)
  stage.classList.toggle('checkPhoto',waiting&&screen().page==='correct')
  app.classList.toggle('result',isResult())
  stage.dataset.kind=src?'photo':'cat'
  const ref=$('#reference')
  ref.replaceChildren()
  if(!src)return
  ref.innerHTML=btn('enlarge','<img alt="" draggable="false"><span>查看原图</span>','snap',titled('查看原图'))
  ref.querySelector('img').src=src
}
function paint(){
  const skin=beforeView?edit().baseline:featurePreview(displayed())
  const select=screen().page==='edit'&&mode==='marks'&&!small&&(!beforeView||same(skin,edit().skin))?(previewSpot??(adding?-1:spot)):-1
  geometryView=drawCat(canvas,skin,pose,{main:true,small,selected:select})
  renderedKey='';highlight()
  canvas.setAttribute('aria-label',`${skinName(skin)}，${pose?'坐下':'站立'}`)
  for(const c of document.querySelectorAll('[data-mini]')){
    const k=c.dataset.mini
    const variant=k==='mine'?saved.skin:draft()?.variants[k]?.skin||starters[k]
    drawCat(c,variant,1,{icon:true})
  }
}
function render(){header();reference();previewTools();body()}
function body(){
  previewSpot=null;hoverKey='';clearPreview()
  switch(screen().page){
    case 'main':mainPanel();break
    case 'home':homePanel();break
    case 'pick':if(isResult())photoResult();else picker();break
    case 'correct':correction();break
    case 'edit':editor();featureSamples();drawMaps();break
  }
  paint()
}
function title(text,actions=''){
  return `<div class="prologue"><h1 id="heading" tabindex="-1">${text}</h1>${actions}</div>`
}
function cards(ids,selected){
  return `<div class="mainArea"><div class="coats" role="group" aria-label="花色">${ids.map(i=>
    btn('coat',`<canvas data-mini="${i}" aria-hidden="true"></canvas>${skinName(draft()?.variants[i]?.skin||starters[i])}<span class="tick">${icon('check',13,3)}</span>`,'card',`${press(i===selected)} data-id="${i}" title="以${coatNames[i]}为基础"`)).join('')}</div></div>`
}
const finish=()=>btn('use',icon('check',18,2.4)+'就用这只','btn accent')
function mainPanel(){
  panel.innerHTML=title('小猫花色')+cards([0,1,2,3,4,5],rootId)+
    `<div class="foot">${saved?`<div class="customSlot">${btn('saved','<canvas data-mini="mine" aria-hidden="true"></canvas>我的猫','btn',press(rootId==='mine'))}${btn('modify',icon('edit',17)+'编辑','btn')}${btn('home',icon('plus',16)+'新定制','btn')}</div>`:
    btn('home',icon('photo',19)+'照片定制'+icon('next',15),'btn')}</div>`
}
function homePanel(){
  const resume=drafts.photo
  panel.innerHTML=title('定制你的小猫')+
    `<div class="mainArea photoEntry">${resume?btn('resume','继续上次的照片定制'+icon('next',16),'small soft'):''}${btn('choose',`<span class="badge">${icon('photo',31,1.75)}</span><span class="dropText">拖入一张猫咪照片</span><span class="hint">选一张能看清脸和花纹的单猫照</span><span class="btn accent link">选择照片</span>`,'dropzone',titled('选择照片'))}</div>`+
    `<div class="foot">${btn('manual',`<span>${icon('cat',20)}自己捏一只</span><span>${drafts.manual?'<small>继续上次</small>':''}${icon('next',16)}</span>`,'btn manual')}</div>`
}
function picker(){
  const d=draft()
  panel.innerHTML=title('选个基础花色')+
    cards([0,4,3,1,2,5,6,7],d.id)+`<div class="foot">${btn('adjust',icon('sliders',17)+'微调细节','btn')}${finish()}</div>`
}
const partNames={base:'毛色',eye:'眼睛',el:'左耳',er:'右耳',tail:'尾巴',tip:'尾尖'}
const eyes={'#F6B847':'琥珀','#B7BA57':'橄榄绿','#8FC497':'浅绿','#76B9A4':'湖绿','#7BC0DE':'浅蓝','#749DD0':'深蓝','#B698CD':'浅紫'}
const furColors={'#14141C':'黑色','#768397':'蓝灰','#614845':'深棕','#AA9177':'浅棕','#E89E4E':'橘色','#F3E1C7':'奶油色','#FFFEFB':'白色'}
const activeSpot=()=>edit().skin.marks[spot]
function selectedColor(){
  const skin=edit().skin
  if(mode==='marks')return activeSpot()?.c
  if(isEar(part))return earColor(skin,part)
  return skin[part]||(part==='tip'&&skin.tail)||skin.base
}
function palette(){
  const colors=mode==='color'&&part==='eye'?eyes:furColors
  const picked=selectedColor().toUpperCase(),extra=!colors[picked]
  return `<div class="colors" role="group" aria-label="颜色">${Object.entries(colors).map(([color,label])=>
    btn('tint',color===picked?icon('check',17,2.6):'','swatch',`data-ink="${color}" style="--c:${color};color:${lightness(color)>139?'#342414':'white'}" ${titled(label)} ${press(color===picked)}`)).join('')}
    <label class="spectrum${extra?' chosen':''}" style="--c:${extra?picked:'#fffefa'};color:${extra&&lightness(picked)<139?'white':'#342414'}" title="自选颜色">${icon(extra?'check':'plus',17,2.4)}<input type="color" aria-label="自选颜色" value="${picked}"></label></div>`
}
/* include controls.js */
/* include features.js */
function editor(){
  const d=edit()
  const historyButtons=`<div class="editbar">${btn('undo',icon('undo'),'',titled('撤销')+(d.past.length?'':' disabled'))}${btn('redo',icon('redo'),'',titled('重做')+(d.future.length?'':' disabled'))}</div>`
  panel.innerHTML=title('微调细节',historyButtons)+
    `<div class="switch" role="group" aria-label="微调方式">${btn('color',icon('edit',15)+'部位上色','',press(mode==='color'))}${btn('features',icon('cat',16)+'局部特征','',press(mode==='features'))}${btn('marks',stampIcon('puff','#725c46',16)+'花斑图案','',press(mode==='marks'))}</div>`+
    `<div id="detail">${mode==='color'?colorControls():mode==='features'?featuresPanel():markControls()}</div><div class="foot">${btn('restore',icon('restart',16)+'还原本次微调','btn',titled('还原本次微调')+(same(d.skin,d.baseline)?' disabled':''))}${finish()}</div>`
}
function track(before){
  const d=edit()
  if(!same(before,d.skin)){
    d.past.push(before)
    if(d.past.length>60)d.past.shift()
    d.future=[]
  }
  body()
}
function change(fn){
  const before=clone(edit().skin)
  fn(edit().skin)
  track(before)
}
function tint(c){
  locked=false;hoverKey=''
  if(mode==='marks'){activeSpot().c=c;return}
  const sk=edit().skin
  if(isEar(part)){
    if(earColor(sk,part)===c)return
    if(earsFollowBase(sk))sk.earBase=sk.base
  }
  sk[part]=c
}
function restorePart(sk){
  const original=edit().baseline
  if(part in original)sk[part]=original[part]
  else delete sk[part]
  if(!isEar(part))return
  if(earsFollowBase(sk))delete sk.earBase
  else if(sk.el==null||sk.er==null)sk.earBase??=original.earBase??sk.base
}
let colorStart,rangeStart
panel.addEventListener('input',e=>{
  const t=e.target
  if(t.type==='range'){rangeStart??=clone(edit().skin);activeSpot().r=Number(t.value);paint();drawMaps()}
  if(t.type==='color'){colorStart??=clone(edit().skin);tint(t.value.toUpperCase());paint()}
})
panel.addEventListener('change',e=>{
  const t=e.target
  if(t.type==='color'){
    const before=colorStart||clone(edit().skin),color=t.value.toUpperCase()
    colorStart=null
    if(mode==='color'&&isEar(part)&&earColor(before,part)===color)edit().skin=before
    else tint(color)
    track(before)
  }
  if(t.id==='size'){const before=rangeStart||clone(edit().skin);rangeStart=null;activeSpot().r=Number(t.value);track(before)}
  if(t.id==='stripes')change(sk=>sk.detail=t.checked)
  if(t.id==='pattern')change(sk=>sk.striped=t.checked)
  if(t.id)document.getElementById(t.id)?.focus({preventScroll:true})
})
function point(e){
  const box=canvas.getBoundingClientRect()
  return [e.clientX-box.left,e.clientY-box.top]
}
const hitAt=e=>geometryView?.find(...point(e))
canvas.addEventListener('pointerdown',e=>{
  if(small||beforeView||screen().page!=='edit'||moving||e.button!==0)return
  const hit=hitAt(e)
  if(!hit){locked=false;pointAt('');highlight();return}
  if(hit.kind==='paw'){
    if(editableFeatures()&&pickFeet)switchFoot(hit.i)
    else openFeatures('socks',true)
    return
  }
  if(hit.kind==='feature'){openFeatures(hit.i);return}
  if(hit.kind!=='mark'){setPart(hit.kind);return}
  mode='marks';spot=hit.i;adding=false;pickFeet=false;hoverKey=''
  const where=activeSpot().where,frame=geometryView.frames[where]
  moving={id:e.pointerId,area:placementArea(where,activeSpot()),frame,start:geometryView.local(...point(e),frame),before:clone(edit().skin)}
  canvas.setPointerCapture(e.pointerId);canvas.style.cursor='grabbing'
  body()
})
canvas.addEventListener('pointermove',e=>{
  if(screen().page!=='edit'||small||beforeView)return
  if(!moving){
    const h=hitAt(e)
    const key=!h||h.kind==='mark'?'':h.kind==='paw'?'foot'+h.i:h.kind==='feature'?h.i:h.kind
    if(e.pointerType==='mouse')pointAt(key)
    canvas.style.cursor=h?.kind==='mark'?'grab':h?'pointer':'default'
    return
  }
  if(moving.id!==e.pointerId)return
  const q=geometryView.local(...point(e),moving.frame),old=moving.before.marks[spot],m=activeSpot()
  const face=m.where==='face'
  const x=cap(old.x+q.x-moving.start.x,-19,face?16:15)
  const y=cap(old.y+q.y-moving.start.y,-13,13)
  if(!moving.area.allows(x,y))return
  Object.assign(m,{x,y})
  paint();drawMaps()
})
canvas.addEventListener('lostpointercapture',e=>{
  if(moving?.id!==e.pointerId)return
  const before=moving.before
  moving=null;canvas.style.cursor='grab';track(before)
})
let continuation
function ask(title,text,label,ok){
  const box=$('#confirm')
  continuation=ok
  box.innerHTML=`<h2 id="question">${title}</h2><p>${text}</p><div class="foot">${btn('cancel','取消','btn','autofocus')}${btn('ok',label,'btn accent')}</div>`
  box.showModal()
}
function restart(){
  const flow=screen().flow
  ask('重新定制？','这份草稿会被清除。已经用上的小猫会保留。','重新定制',()=>{
    leaveFlow('home',()=>{drafts[flow]=null})
  })
}
function useCat(){
  const chosen={skin:clone(edit().skin),image:draft().image}
  const save=()=>leaveFlow('main',()=>{
    drafts[screen().flow]=null;drafts.mine=null
    saved=chosen;rootId='mine'
  })
  if(saved&&screen().flow!=='mine')ask('替换「我的猫」？','定制位只能放一只小猫。替换后，之前的定制会被覆盖。','替换',save)
  else save()
}
function showPhoto(){
  const box=$('#lightbox')
  box.innerHTML=`<img alt="参考照片"><div class="prologue">参考照片${btn('close',icon('close',17)+'关闭','small soft','autofocus')}</div>`
  box.querySelector('img').src=draft().image.src;box.showModal()
}
/* include result.js */
/* include import.js */
$('#upload').addEventListener('change',e=>{readPhoto(e.target.files[0]);e.target.value=''})
for(const name of ['dragover','dragleave','drop'])document.addEventListener(name,e=>{
  e.preventDefault()
  const zone=e.target.closest('.dropzone,.result #workspace')
  if(pending||document.querySelector('dialog[open]'))return
  panel.querySelector('.dropzone,.portrait')?.classList.toggle('over',!!zone&&name==='dragover')
  if(name==='drop'&&zone)readPhoto(e.dataTransfer.files[0])
})
for(const el of document.querySelectorAll('dialog'))el.addEventListener('click',e=>{
  if(e.target===el)el.close()
})
function chooseCoat(id){
  if(screen().page==='correct'){setMatch(id);return}
  if(route==='main')rootId=id
  else{
    draft().id=id
    draft().variants[id]??=series(starters[id])
  }
  body()
}
document.addEventListener('click',e=>{
  const target=e.target.closest('button[data-do]')
  if(!target||target.disabled||pending)return
  const key=target.dataset.do, old=route, isKeyboard=e.detail===0
  if(['back','manual','adjust','use','restart','home','modify'].includes(key)){openFileId++;endScan()}
  const index=target.dataset.id, color=target.dataset.ink
  const operate={
    back,home:()=>enter('home'),manual:()=>{drafts.manual??=branch(0);enter('manual')},
    choose:()=>$('#upload').click(),resume:()=>enter('photo'),enlarge:showPhoto,
    modify:()=>{drafts.mine??=Object.assign(branch(saved.skin.id,saved.image,saved.skin),{fromSaved:true,first:saved.skin.id});enter('mine')},
    cancelFix:back,fix:()=>enter(screen().flow==='mine'?'minePick':'photoPick'),original:()=>setMatch(draft().first),
    adjust:()=>enter(screen().more),coat:()=>chooseCoat(Number(index)),saved:()=>chooseCoat('mine'),
    restart,use:useCat,ok:()=>{$('#confirm').close();continuation()},cancel:()=>$('#confirm').close(),close:()=>$('#lightbox').close(),
    features:()=>openFeatures(),feature:()=>selectFeature(target.dataset.feat),
    toggleFeature:()=>selectFeature(target.dataset.toggle,true),cut:()=>changeFeature({cut:target.dataset.cut}),
    localTone:()=>changeFeature({color:target.dataset.tone}),
    feet:()=>toggleFeet(true),finishFeet:()=>toggleFeet(false),foot:()=>switchFoot(Number(target.dataset.foot)),
    color:()=>setPart(part),marks:openMarks,part:()=>setPart(target.dataset.part),
    add:()=>{adding=!adding;site=activeSpot()?.where||'body';body()},
    shape:()=>{
      if(adding)addSpot(target.dataset.shape)
      else if(target.getAttribute('aria-pressed')!=='true')change(()=>activeSpot().shape=target.dataset.shape)
    },
    site:()=>pickSite(target.dataset.site),
    single:()=>{locked=false;change(restorePart)},
    spot:()=>{adding=false;spot=Number(target.dataset.index);body()},
    remove:()=>change(s=>s.marks.splice(spot,1)),tint:()=>change(()=>tint(color)),
    undo:()=>historyStep(true),redo:()=>historyStep(false),
    restore:()=>change(()=>edit().skin=clone(edit().baseline))
  }
  if(['stand','sit','scale','night'].includes(key)){
    if(key==='scale')small=!small
    else if(key==='night')night=!night
    else pose=Number(key==='sit')
    previewTools()
    if(key==='scale'&&screen().page==='edit')body()
    else paint()
  }else {
    if(['undo','redo','restore'].includes(key)){
      locked=false
      if(mode==='marks')adding=false
      if(key==='restore')pickFeet=false
    }
    operate[key]?.()
  }
  if(isKeyboard&&route===old&&!document.querySelector('dialog[open]')){
    const extra=['feat','tone','foot','toggle','cut'].find(k=>target.hasAttribute('data-'+k))
    const selector=key==='feature'&&pickFeet?'[data-cut][aria-pressed="true"]':extra?`[data-${extra}="${target.dataset[extra]}"]`:key==='feet'?'[data-foot]':key==='finishFeet'?'[data-do="feet"]':target.dataset.part?`[data-part="${target.dataset.part}"]`:target.dataset.shape?`[data-shape="${target.dataset.shape}"]`:target.dataset.site?`[data-site="${target.dataset.site}"]`:index?`[data-id="${index}"]`:color?`[data-ink="${color}"]`:target.dataset.index?`[data-index="${target.dataset.index}"]`:`[data-do="${key}"]`
    $(selector)?.focus({preventScroll:true})
  }
})
/* include highlight.js */
display(['main'],true);record(true)
display(['main','home'],true);record()
const resizePreview=new ResizeObserver(()=>{paint();featureSamples();drawMaps()})
resizePreview.observe(stage);resizePreview.observe(panel)
})()
