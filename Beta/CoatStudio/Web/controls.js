// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// 色块缩略图直接使用绘制器的路径。新加的云斑使用更清晰的轮廓，保留原来模板上的云纹。
shapes.puff='M-.62 .58C-1.16 .44-1.13-.34-.7-.47C-.69-.91-.23-1.09 .09-.81C.46-1.06 .9-.7 .79-.32C1.18-.1 1 .55 .61 .57C.58 1 .06 1.09-.21 .83C-.4 1-.7 .84-.62 .58Z'
const stampNames={round:'圆斑',puff:'云斑',heart:'爱心'}
const zones={face:'脸上',body:'身上'}
function stampIcon(shape,color='#493528',width=24){
  return `<svg viewBox="-1.15 -1.15 2.3 2.3" width="${width}" height="${width}" aria-hidden="true"><path d="${shapes[shape]}" fill="${color}" stroke="${lightness(color)>201?'#bfa98d':color}" stroke-width=".075" stroke-linejoin="round"/></svg>`
}
// 主体与部位图示共用配色。浅色部位保留细轮廓。
function partIcon(key,s=edit().skin){
  const fur=s.base,dim='#d9caba',line='#674b39'
  const shade=c=>lightness(c)>196?'#ad9681':blend(c,'#2a1e1a',.22)
  const outline=(color,d,w=1.2)=>`<path d="${d}" fill="${color}" stroke="${shade(color)}" stroke-width="${w}"/>`
  const earD='M6 14Q4 2 7 3Q10 4 15 10Z',headD='M4 17Q4 8 15 8Q26 8 26 17Q26 25 15 25Q4 25 4 17Z'
  const detail=`<path d="M10 16v1m10-1v1m-6 2h2" stroke="${lightness(fur)<116?'#fff3da':'#432c21'}" stroke-linecap="round" stroke-width="2.1"/>`
  const ears=(c1,c2)=>outline(c1,earD)+`<g transform="translate(30,0) scale(-1 1)">${outline(c2,earD)}</g>`
  let symbol=''
  if(key==='base'||key==='face')symbol=ears(earColor(s,'el'),earColor(s,'er'))+outline(fur,headD)+detail
  if(key==='body')symbol=`<path d="M9 16Q1 16 3 8" fill="none" stroke="${line}" stroke-width="3.2" stroke-linecap="round"/>`+outline(line,'M7 17Q7 12 14 12H21V24H18L16 21H12V24H9Z')+outline(line,'M16 14L16 6L20 8H23L26 6V14Q21 19 16 14Z')
  if(key==='eye')symbol=`<ellipse cx="15" cy="15" rx="10" ry="10.7" fill="${s.eye}" stroke="${shade(s.eye)}" stroke-width="1.35"/><ellipse cx="15" cy="15.7" rx="6.8" ry="8.6" fill="#241e20"/><circle cx="12.5" cy="10.8" r="2.25" fill="#fff"/>`
  if(key==='el'||key==='er'){
    const outer=earColor(s,key)
    symbol=`<g ${key==='er'?'transform="translate(30 0) scale(-1 1)"':''}>`+
    outline(outer,'M5 22Q3 5 6 3C8 2 17 12 20 16L13 23Z')+
    `<path d="M8 8 15.6 17 7 20Z" fill="${blend(outer,'#fa9b91',.68)}"/>`+
    outline('#f4e7d8','M3 22Q10 12 24 16L27 24H4Z',.9)+`<path d="M4 24h22" stroke="#f4e7d8" stroke-width="2"/></g>`
  }
  if(key==='paw'){
    const color=activeFeatures(s).socks?.color||fur
    symbol=`<g transform="rotate(-10 15 15)" fill="${color}" stroke="${shade(color)}" stroke-width="1.2"><ellipse cx="5.5" cy="12" rx="2.45" ry="3.65" transform="rotate(-20 5 12)"/><ellipse cx="11.6" cy="7.8" rx="2.55" ry="3.7"/><ellipse cx="18.8" cy="7.8" rx="2.55" ry="3.7"/><ellipse cx="24.5" cy="12.2" rx="2.45" ry="3.65" transform="rotate(24 25 12)"/><path d="M8 19Q15 9 22 19C26 24 21 27 17 25Q15 24 12 25C7 27 4.5 23 8 19Z"/></g>`
  }
  if(key==='tail'||key==='tip'){
    const base=key==='tail'?(s.tail||fur):dim,tip=key==='tip'?(s.tip||s.tail||fur):dim
    const d='M5 23Q16 23 16 14Q16 4 24 6'
    symbol=`<g stroke-linecap="round" fill="none"><path d="${d}" stroke="${shade(base)}" stroke-width="9"/><path d="${d}" stroke="${base}" stroke-width="7"/><path d="M16.65 10.4Q18 4.6 24 6" stroke="${shade(tip)}" stroke-width="8.7"/><path d="M16.65 10.4Q18 4.6 24 6" stroke="${tip}" stroke-width="6.8"/><path d="m12.7 8.8 7.2 3" stroke="#fffefa" stroke-width="1.15"/></g>`
  }
  return `<svg aria-hidden="true" viewBox="0 0 30 30" width="29" height="29" stroke-linejoin="round">${symbol}</svg>`
}
function colorControls(){
  const d=edit(),sk=d.skin
  const buttons=Object.entries(partNames).map(([k,label])=>btn('part',partIcon(k)+`<span>${label}</span>`,'partChoice',`data-part="${k}" ${press(part===k)} ${titled(label)}`))
  const stripes=part==='base'&&sk.photoType?`<label class="stripe"><input type="checkbox" id="pattern"${sk.striped?' checked':''}>条纹</label>`:part==='base'&&[1,6].includes(sk.id)?`<label class="stripe"><input type="checkbox" id="stripes"${sk.detail?' checked':''}>加密条纹</label>`:''
  const reset=(sk[part]??null)!==(d.baseline[part]??null)?btn('single',icon('undo',14)+'还原'+partNames[part],'restorePart'):''
  return `<div class="parts" role="group" aria-label="上色部位">${buttons.join('')}</div>`+
    `<div class="shadeRow"><b>${part==='base'?'基础毛色':partNames[part]+'颜色'}</b>${reset}${stripes}</div>`+palette()
}
let adding=false,site='body'
const markLimit=6
function markControls(){
  const items=edit().skin.marks,n=items.length
  spot=cap(spot,0,Math.max(n-1,0))
  if(!n)adding=true
  if(n>=markLimit)adding=false
  const m=adding?null:activeSpot()
  const chips=items.map((u,i)=>btn('spot',`<canvas aria-hidden="true" data-map="${i}"></canvas>`,'chip',`data-index="${i}" ${press(!adding&&spot===i)} ${titled(`花斑 ${i+1}，${zones[u.where]}的${stampNames[u.shape]||'云斑'}`)}`)).join('')
  const limit=n>=markLimit
  const ribbon=n?`<div class="ribbon" role="group" aria-label="我的花斑">${chips}
    ${btn('add',limit?n+'/'+markLimit:icon(adding?'close':'plus',16),'adder',titled(limit?'已放满六块花斑':adding?'取消添加':'添加花斑')+(limit?' disabled':''))}
    ${m?btn('remove',icon('delete',17),'remove',titled('删除这块花斑')):''}</div>`:''
  const stamps=Object.entries(stampNames).map(([key,label])=>btn('shape',stampIcon(key,'#493528',m?20:30)+`<span>${label}</span>`+(m?'':icon('plus',15,2)),'stamp',`data-shape="${key}" ${m?press((m.shape==='cloud'?'puff':m.shape)===key):''} ${titled((m?'换成':'添加')+label)}`)).join('')
  const places=Object.entries(zones).map(([k,v])=>btn('site',partIcon(k)+v,'location',`data-site="${k}" ${press(k===(m?.where||site))}`)).join('')
  const row=`<div class="placeRow"><div class="sites" role="group" aria-label="花斑位置">${places}</div>${m?`<label for="size">大小</label><input type="range" id="size" min="1.5" max="13" step=".05" value="${m.r}" aria-label="花斑大小">`:`<span class="tip">${n?'点图案添加新花斑':'选好位置，点图案添加'}</span>`}</div>`
  const shapesLine=`<div class="stamps" role="group" aria-label="${m?'修改花斑形状':'选择图案添加'}">${stamps}</div>`
  return `<div class="spots ${m?'editing':'adding'} ${n?'':'fresh'}">${ribbon}${n?shapesLine+row+(m?palette():''):row+shapesLine}</div>`
}
// 位置缩略图保持同一方向。暖色圆点标出当前斑，低饱和底色保留其余斑块的位置。
function drawMaps(){
  if(mode!=='marks'||screen().page!=='edit')return
  const source=edit().skin
  panel.querySelectorAll('[data-map]').forEach(c=>{
    const i=Number(c.dataset.map)
    const model={...starters[0],base:'#aaa399',eye:'#e5d1ae',marks:source.marks.map((m,j)=>({...m,c:i===j?m.c:'#827a71'}))}
    drawCat(c,model,0,{icon:true,featureIcon:true,locate:i})
  })
}
