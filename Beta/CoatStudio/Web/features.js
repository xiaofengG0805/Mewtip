// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// 特征的启用状态、颜色和爪子选择都随当前底稿存放。关掉只隐藏。
const featureNames={forehead:'额头斑',bridge:'鼻梁',chin:'下巴',chest:'胸口',belly:'肚皮',socks:'爪子'}
const featureTones={'#FFFCF4':'暖白','#F4D6A1':'奶油','#EB9945':'橘色','#895B43':'棕色','#8391A4':'蓝灰','#24232B':'墨黑'}
const footLabels=[[1,'左前'],[3,'右前'],[0,'左后'],[2,'右后']]
let featureKey='forehead',tryFeature='',tryTone='',suppressHover='',pickFeet=false
const editableFeatures=()=>screen().page==='edit'&&mode==='features'
function readFeature(sk,key){
  return sk.features?.[key]||{on:false,color:detailDefault(sk),...(key==='socks'?{mask:15,cut:'sock'}:{})}
}
function ensureFeature(sk,key){
  sk.features??={}
  return sk.features[key]??=readFeature(sk,key)
}
function clearPreview(){tryFeature='';tryTone=''}
function featurePreview(skin){
  if(!editableFeatures()||beforeView||(!tryFeature&&!tryTone))return skin
  const key=tryFeature||featureKey
  const f=readFeature(skin,key)
  return {...skin,features:{...skin.features,[key]:{...f,on:true,color:tryTone||f.color}}}
}
function featureSamples(){
  if(!editableFeatures())return
  const skin=edit().skin
  for(const tile of panel.querySelectorAll('[data-example]')){
    const name=tile.dataset.example, f=readFeature(skin,name)
    const faceOnly=['forehead','bridge','chin'].includes(name)
    const reference=lightness(f.color)<118?{...starters[4],base:'#DBCEBD'}:starters[0]
    const sample={...reference,features:{[name]:{...f,on:true}}}
    drawCat(tile,sample,faceOnly||name==='chest'?1:0,{icon:true,faceOnly,featureIcon:true})
  }
}
function feetOptions(f){
  const cutIcon=type=>{
    const edge=type==='toe'?35:19
    const body=lightness(f.color)>133?'#24232B':'#DCCBB7'
    return `<svg width="38" height="48" viewBox="0 0 42 55" aria-hidden="true"><path fill="${body}" d="M6 3H33V34Q47 51 28 52H19Q6 52 6 40Z"/><path fill="${f.color}" stroke="#97775166" stroke-width="1" d="M6 ${edge}q13-3 27 0V34Q47 51 28 52H19Q6 52 6 40Z"/></svg>`
  }
  const types=['toe','sock'].map((v,i)=>btn('cut',cutIcon(v)+(i?'袜子':'脚尖'),'cut',`data-cut="${v}" ${press(f.cut===v)}`)).join('')
  const paws=footLabels.map(([i,label])=>{
    const on=!!(f.on&&(f.mask&(1<<i)))
    return btn('foot',partIcon('paw',{base:on?'#443326':'#c9c0b4'})+label,'footItem',`data-foot="${i}" ${press(on)} ${titled(label+'爪')}`)
  }).join('')
  return `<div class="footDetails"><div class="cuts" role="group" aria-label="爪子样式">${types}</div><div class="feetGroup" role="group" aria-label="选择要上色的爪子">${paws}</div></div>`
}
function featuresPanel(){
  const skin=edit().skin
  const f=readFeature(skin,featureKey)
  const cards=pickFeet?feetOptions(f):`<div class="featureGrid" role="group" aria-label="局部特征">${Object.entries(featureNames).map(([name,label])=>{
    const enabled=readFeature(skin,name).on
    const art=`<canvas data-example="${name}" aria-hidden="true"></canvas><span>${label}</span>`
    const checkbox=btn('toggleFeature',`<span>${enabled?icon('check',12,3):''}</span>`,'featureToggle',`data-toggle="${name}" role="checkbox" aria-checked="${enabled}" ${titled((enabled?'隐藏':'显示')+label)}`)
    return `<div class="featureCell">${btn('feature',art,'featureCard',`data-feat="${name}" ${press(name===featureKey)} aria-label="${label}"`)}${checkbox}</div>`
  }).join('')}</div>`
  // 原型自带的爪色替换最接近的常用色，保证首屏有勾选且随时能选回。
  const original=starters[skin.id].features?.[featureKey]?.color
  const replace=original&&(lightness(original)>165?'#F4D6A1':'#895B43')
  const tones=Object.entries(featureTones).map(pair=>pair[0]===replace?[original,'模板原色']:pair)
  const colors=tones.map(([tone,label])=>
    btn('localTone',tone===f.color&&f.on?icon('check',13,2.8):'','localSwatch',`data-tone="${tone}" style="--c:${tone};color:${lightness(tone)>142?'#443123':'white'}" ${press(tone===f.color&&f.on)} ${titled(label)}`)).join('')
  const extra=pickFeet?btn('finishFeet',icon('check',14)+'完成','chooseFeet',titled('完成选爪')):featureKey==='socks'?btn('feet',(f.cut==='toe'?'脚尖':'袜子')+icon('next',13),'chooseFeet',titled('选爪子')):''
  const name=featureNames[featureKey]
  return `<div class="localFeatures">${cards}<div class="localOptions"><span>${name}</span><div class="localColors" role="group" aria-label="${name}颜色">${colors}</div>${extra}</div></div>`
}
function openFeatures(key=featureKey,feet=false){
  mode='features';hoverKey='';locked=false;pickFeet=feet;featureKey=key
  clearPreview();body()
}
function selectFeature(key,toggle=false){
  featureKey=key
  pickFeet=key==='socks'&&!toggle
  suppressHover=key
  const f=readFeature(edit().skin,key)
  if(!toggle&&f.on){body();return}
  change(sk=>{ensureFeature(sk,key).on=toggle?!f.on:true})
}
function switchFoot(i){
  change(sk=>{
    const f=ensureFeature(sk,'socks')
    const mask=(f.on?f.mask:0)^(1<<i)
    f.on=mask!==0
    if(mask)f.mask=mask
  })
}
function changeFeature(values){
  change(sk=>Object.assign(ensureFeature(sk,featureKey),values,{on:true}))
}
function toggleFeet(on){
  featureKey='socks';pickFeet=on;body()
}
panel.addEventListener('pointermove',e=>{
  if(!editableFeatures()||e.pointerType!=='mouse'||beforeView)return
  const button=e.target.closest('[data-feat],[data-tone],[data-toggle]')
  const key=button?.dataset.feat||button?.dataset.toggle
  if(key!==suppressHover)suppressHover=''
  const next=button?.dataset.feat&&key!==suppressHover&&!readFeature(edit().skin,key).on?key:''
  const color=button?.dataset.tone||''
  if(next!==tryFeature||color!==tryTone){tryFeature=next;tryTone=color;paint()}
  if(!e.target.closest('[data-foot]'))pointAt(key&&!next&&readFeature(edit().skin,key).on?key:'')
})
panel.addEventListener('pointerleave',()=>{
  suppressHover=''
  if(tryFeature||tryTone){clearPreview();paint()}
  if(editableFeatures())pointAt('')
})
document.addEventListener('keydown',e=>{
  if(e.key==='Escape'&&pickFeet&&editableFeatures()&&!document.querySelector('dialog[open]')){
    e.preventDefault();e.stopImmediatePropagation()
    toggleFeet(false)
    panel.querySelector('[data-do=feet]')?.focus({preventScroll:true})
  }
},true)
