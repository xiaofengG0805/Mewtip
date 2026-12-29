// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// 形象是和用户手调相同的数据。取样只在导入时执行，切换姿势、换色和撤销都不重新跑识别。
function inferPhoto(packet){
  if(!packet||packet.reason)return {reason:packet?.reason||'unavailable'}
  const s=coatSamples(packet)
  if(!s||s.hi-s.lo<13||s.hi<19)return {reason:'light'}
  const {statsAll:z,bs,fs,tex,hi,lo,mid,pct,ratio,face,d,limit}=s
  const uncertain=!!packet.basic||packet.fallback
  const bright=ratio(s.hair,c=>s.neutral(c)&&c.l>200)
  const softBlack=ratio(s.hair,c=>c.l<52)
  const {primary,clearWhite,amberCast,oranges,uniform,reachesFrame,paired}=colorFields(s)
  const mainWarm=oranges[0]?.share||0
  const lightArea=clearWhite[0]?.share||0
  const veryPale=hi>179&&mid>131&&lo>94&&z.soft<.19&&z.black<.045&&z.pale>.36
  const faintWarm=veryPale&&mainWarm>.035&&oranges[0].border<.012&&z.soft>.065
  const striped=tex.energy>.11||tex.bands>.043||tex.energy>.058&&z.temp>7&&z.soft>.065&&z.orange<.16||
    tex.energy>.05&&z.black>.20&&z.pale>.1&&fs.lum>bs.lum+25&&bright<.06&&z.temp>-9
  const twoTone=hi-lo>116&&z.black>.106&&z.pale>.075&&lightArea>.027
  const darkFace=face&&fs.n>=28&&s.cheeks.every(x=>s.stats(x).lum<bs.lum-23)&&fs.lum+42<bs.lum
  const chestStats=s.stats(s.chest)
  const maskAndBib=face&&fs.black>.5&&fs.orange<.18&&chestStats.n>20&&chestStats.lum>fs.lum+65&&z.pale<.115&&z.soft>.23
  const pointed=maskAndBib||darkFace&&bs.lum>118&&z.black>.07&&
    (s.eyes==='blue'||z.temp>12&&z.warm<.13&&z.soft>.20&&tex.energy<.10)
  const copper=ratio(s.hair,c=>s.orange(c)&&c.r-c.b>64)
  const orangeBody=z.orange>.32&&z.warm>.15&&z.temp>18
  const distributed=mainWarm>.033&&(oranges[1]?.share||0)>.026
  const patchy=!amberCast&&!reachesFrame&&(
    twoTone&&(z.warm>.06&&copper>.024&&softBlack>.13||z.orange>.028&&z.soft>.055&&bright>.105&&z.temp<11&&z.warm>.009)||
    distributed&&z.black>.11&&z.pale>.08&&lightArea>.016)
  const sooty=z.black>.19&&z.warm>.055&&z.pale<.15&&hi>72&&!reachesFrame&&
    (z.black>.39||tex.energy>.13&&tex.bands>.05&&z.soft>.35)
  const charcoal=(mid<56&&z.black>.32&&hi<146)||(uniform>.42&&reachesFrame)||(bs.lum<80&&z.temp< -28)
  const gray=mid>50&&mid<184&&z.temp<17&&z.soft<.37&&bright<.085&&(softBlack<.12||z.temp< -6&&lightArea<.04)
  let id,type
  if(pointed){id=7;type='重点色'}
  else if(faintWarm){id=1;type='橘白猫'}
  else if(veryPale){id=4;type='白猫'}
  else if(amberCast&&z.black>.15){id=2;type='黑白猫'}
  else if(sooty){id=5;type='玳瑁'}
  else if(charcoal){id=0;type='黑猫'}
  else if(patchy){id=5;type='三花猫'}
  else if(orangeBody){id=1;type=z.pale>.16?'橘白猫':'橘虎斑'}
  else if(striped){id=6;type='狸花猫'}
  else if(gray){id=3;type='蓝灰猫'}
  else if(twoTone){id=2;type='黑白猫'}
  else if(z.black>.52){id=0;type='黑猫'}
  else if(mid>158&&z.pale>.37&&z.soft<.22){id=4;type='白猫'}
  else if(z.warm>.12&&z.soft>.42){id=1;type=z.pale>.17?'橘白猫':'橘虎斑'}
  else if(z.soft<.38&&z.temp<22&&mid<179){id=3;type='蓝灰猫'}
  else return {reason:'color'}
  const hex=a=>'#'+a.map(v=>limit(Math.round(v),0,255).toString(16).padStart(2,'0')).join('').toUpperCase()
  const rgb=(list,seed)=>{
    if(list.length<9)return seed
    return hex(['r','g','b'].map(k=>pct(list,c=>c[k])))
  }
  // 保留识别到的冷暖与明暗，限制摄影阴影和反光在小尺寸下的影响。
  const tint=(group,seed,k)=>blend(seed,rgb(group,seed),k).toUpperCase()
  const neutral=s.hair.filter(s.neutral)
  const dilute=id===5&&z.warm<.14&&z.soft>.30
  const ink=tint(s.hair.filter(s.black),dilute?'#665A55':'#1B1923',.21)
  const white=tint(neutral.filter(c=>c.l>Math.max(192,hi*.88)),'#FFFDF6',.15)
  const ginger=tint(s.hair.filter(s.orange),dilute?'#E9BB89':'#EB9C46',.30)
  const grayTone=tint(neutral,mid>128?'#9EA8BB':'#778398',.30)
  const tabby=tint(s.fur,z.temp>9?'#AC9072':'#938B86',.25)
  const point=tint(s.front,'#553D37',.25)
  const darkCoat=id===0||type==='玳瑁'||id===2&&!amberCast&&z.black>z.pale*.93
  const base=faintWarm?white:darkCoat?ink:[ink,ginger,white,grayTone,white,white,tabby,tint(s.fur,'#F8E6C8',.22)][id]
  const iris={blue:'#83C6EC',green:'#B6C46A',gold:'#F5B94F'}
  const measuredEye=paired?'blue':pointed&&s.eyes==='gold'&&d<25?null:s.eyes
  const eye=iris[measuredEye]||'#F3BE62'
  const sk=coat(id,base,eye,{features:{},striped:(id===1&&!faintWarm)||id===6})
  const feature=(key,properties={})=>sk.features[key]={on:true,color:'#FFFCF4',...properties}
  const backup=key=>s.stats(s[key])
  const bib=backup('chest'),strip=backup('bridge'),muzzle=backup('chin'),top=backup('forehead')
  const canWhite=face&&[0,1,2,5,6,7].includes(id)
  const reliable=(region,threshold)=>region.n>=14&&region.pale>=threshold&&region.lum>mid+13
  if(canWhite){
    if((reliable(bib,.34)&&bib.lum>=109||darkCoat&&bib.pale>.11&&bib.n>=24&&s.pct(s.chest,c=>c.l,.94)>112)&&(!pointed||bib.pale>.65)){
      feature('chest', {compact:bib.pale<.36})
    }
    if((id!==7||s.eyes==='blue'||strip.pale>.32&&strip.lum>fs.lum+38)&&reliable(strip,id===7?.32:.46)&&strip.pale>Math.min(...s.cheeks.map(l=>ratio(l,s.pale)))+.22)feature('bridge')
    if(reliable(muzzle,.49)&&(!pointed||muzzle.pale>.73))feature('chin')
    if(darkCoat&&reliable(top,.64)&&strip.pale<.39)feature('forehead')
    if(id===0&&sk.features.chest)type='黑猫 · 白胸'
  }
  if(id===0&&!sk.features.chest&&lightArea>.012&&primary.y>s.h*.35&&primary.y<s.h*.91&&!reachesFrame&&mid<52){
    feature('chest',{compact:true});type='黑猫 · 白胸'
  }
  const paws=['left_back_paw','left_front_paw','right_back_paw','right_front_paw']
  let mask=0,tall=0
  if(![3,4].includes(id))paws.forEach((k,i)=>{
    const p=s.joint(k,.46)
    if(!p)return
    const foot=s.near(p,limit(d*.245,4.4,14)),a=s.stats(foot)
    if(foot.length<15)return
    if(pointed&&a.lum<bs.lum-34&&a.pale<.22){mask|=1<<i;tall++;return}
    if(pointed||a.pale<.33||a.lum<=mid+(id===1?6:24)||a.lum<102||id===6&&!sk.features.chest)return
    mask|=1<<i
    const joint=s.joint(k.replace('paw','knee'),.40)
    if(joint){
      const above=s.near({x:p.x*.68+joint.x*.32,y:p.y*.68+joint.y*.32},limit(d*.18,3,10))
      if(above.length>=10&&ratio(above,s.pale)>.47)tall++
    }
  })
  if(mask&&!faintWarm)feature('socks',{mask,cut:tall?'sock':'toe',color:pointed?point:'#FFFCF4'})
  const add=(where,x,y,r,c,shape='cloud')=>{
    if(sk.marks.length>=6||c===base)return
    const round=v=>Math.round(v*20)/20
    sk.marks.push({...mark(where,round(x),round(y),round(r),c,shape),key:'photo-'+sk.marks.length})
  }
  const zones=id===5||id===2
  if(faintWarm){
    const patch=oranges[0]
    add('body',-13+patch.x/s.w*13,-5+patch.y/s.h*7,4.8,tint(s.hair.filter(s.orange),'#EDB87C',.28))
  }
  if(pointed){
    sk.point=point;sk.el=point;sk.er=point;sk.tail=point
  }else if(zones){
    const colors={ink,ginger,white}
    const accent=(samples,ear=false)=>{
      const a=s.stats(samples)
      if(a.n<10)return null
      if(id===5&&a.orange>(ear?.16:.18)&&a.orange>a.black*.64)return ginger
      if(a.black>(ear?.24:.15))return ink
      if(a.pale>.48&&darkCoat)return white
      return null
    }
    if(face){
      const ears=['left_ear_middle','right_ear_middle'].map(key=>s.joint(key,.48)).filter(Boolean).sort((a,b)=>a.x-b.x)
      for(let j=0;j<2;j++){
        const flank=s.cheeks[j],pigment=accent(flank)
        const e=ears.length===2?ears[j]:ears.find(p=>(p.x<s.mx)===(j===0))
        const tone=(e&&accent(s.near(e,Math.max(3,d*.33)),true))||pigment
        if(tone&&tone!==base)sk[j?'er':'el']=tone
        if(pigment&&pigment!==base){
          const field=flank.filter(pigment===ink?s.black:pigment===white?s.pale:s.orange)
          const x=limit(pct(field,p=>p.u)*13,j?4.5:-11,j?11:-4.5)
          const y=limit(pct(field,p=>p.v)*12-1,-9,5)
          add('face',x,y,limit(4.5+field.length/Math.max(1,flank.length)*11,4.5,11.8),pigment,j?'round':'cloud')
        }
      }
    }
    if(sk.el||sk.er)sk.earBase=base
    const tail=s.joint('tail_bottom',.48),tip=s.joint('tail_top',.52)
    const tailTone=tail&&accent(s.near(tail,Math.max(6,d*.32)),true)
    if(tailTone&&tailTone!==base)sk.tail=tailTone
    if(tip){
      const end=accent(s.near(tip,Math.max(4,d*.22)),true)
      if(end&&end!==(sk.tail||base))sk.tip=end
    }
    if(s.fur.length>s.hair.length*.18&&!amberCast){
      for(const b of coatIslands(s,base,colors,id===5)){
        if(sk.marks.filter(m=>m.where==='body').length>=4)break
        add('body',b.x,b.y,b.r,b.color,b.shape)
      }
    }
  }
  sk.originalBase=base;sk.photoType=type
  const present=Object.keys(sk.features)
  return {skin:sk,confidence:!face||uncertain||sooty?'limited':'normal',evidence:{face,iris:measuredEye,features:present,spots:sk.marks.length}}
}
