// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

// macOS 版把用户选择的字节送到同一应用的 Vision。独立网页只能做色彩初选。
const visionBridge=globalThis.webkit?.messageHandlers?.mewtipVision
const reasons={multi:'照片里有几只小动物。换张单猫照，或直接手选。',none:'没看清小猫。可以保留照片，自己选个花色。',small:'小猫离得有点远。试试近照，也可以手选。',mask:'背景有点复杂。可以保留原图，自己选花色。',light:'光线太暗或反差太小。试试自然光下的照片。',unavailable:'本机识别暂时不可用。可以保留原图手选。'}
function browserEstimate(img){
  const scale=Math.min(1,260/Math.max(img.naturalWidth,img.naturalHeight))
  const w=Math.round(scale*img.naturalWidth),h=Math.round(scale*img.naturalHeight)
  if(Math.min(w,h)<48)return {reason:'small'}
  const c=document.createElement('canvas');c.width=w;c.height=h
  const g=c.getContext('2d',{willReadFrequently:true})
  g.drawImage(img,0,0,w,h)
  const data=g.getImageData(0,0,w,h).data
  const edge=new Map(),middle=new Map(),arr=[]
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    const i=4*(y*w+x)
    if(data[i+3]<180)continue
    const r=((x/w-.5)/.44)**2+((y/h-.5)/.44)**2
    const key=(data[i]>>5)*64+(data[i+1]>>5)*8+(data[i+2]>>5)
    if(r>1.05)edge.set(key,(edge.get(key)||0)+1)
    if(r<.43)middle.set(key,(middle.get(key)||0)+1)
    arr.push({i,key,r})
  }
  for(const {i,key,r} of arr){
    const contrast=((middle.get(key)||0)+18)/((edge.get(key)||0)+18)
    if(r>.99||r>.34&&contrast<1.18||contrast<.27||r>.65&&contrast<2.8)data[i+3]=0
  }
  const result=inferPhoto({w,h,matte:data,basic:true})
  // 网页不具备前景和器官定位，禁用从背景推测的斑位与细节。
  if(!result.skin)return result
  let id=result.skin.id
  // 中心是一大片冷白、边缘纹理杂乱时，避免把草地和树枝识别成条纹。
  const core=arr.filter(o=>o.r<.16)
  const white=core.filter(({i})=>Math.min(data[i],data[i+1],data[i+2])>166&&Math.abs(data[i]-data[i+2])<48).length
  const black=core.filter(({i})=>Math.max(data[i],data[i+1],data[i+2])<75).length
  if(core.length>140&&white>core.length*.40&&black<core.length*.16&&id!==5)id=4
  return {skin:clone(starters[id]),confidence:'limited',basic:true}
}
function readSource(file){
  return new Promise((resolve,reject)=>{
    const r=new FileReader()
    r.onload=()=>resolve(r.result)
    r.onerror=reject
    r.readAsDataURL(file)
  })
}
let waitingToken=0
function endScan(){
  clearTimeout(waitingToken);waitingToken=0
  app.removeAttribute('aria-busy')
  if($('#status').dataset.scan){delete $('#status').dataset.scan;message()}
}
async function readPhoto(file){
  if(!file)return
  const token=++openFileId
  endScan()
  if((!/^image\/(jpeg|pjpeg|png|webp|heif|heic|avif|tiff|bmp|gif)$/i.test(file.type)&&!/\.(?:jpg|jpeg|png|webp|heic|heif|avif)$/i.test(file.name)||/svg/i.test(file.type))){
    message('请选一张 JPG、PNG 或 HEIC 照片');return
  }
  if(file?.size>36*1024*1024){message('照片太大了，试试 36 MB 以内的图片');return}
  app.setAttribute('aria-busy','true')
  waitingToken=setTimeout(()=>{
    if(token!==openFileId)return
    clearTimeout(notice);$('#status').dataset.scan='1';$('#status').textContent='正在看小猫的花色…'
  },330)
  try{
    let src=await readSource(file),result
    if(token!==openFileId)return
    if(visionBridge){
      const packet=await visionBridge.postMessage(src.slice(src.indexOf(',')+1))
      if(token!==openFileId)return
      if(!packet?.src)throw Error('decode')
      src=packet.src
      result=inferPhoto(packet)
    }
    const img=new Image();img.src=src;await img.decode()
    if(token!==openFileId)return
    result??=browserEstimate(img)
    endScan()
    setPhoto({src,estimate:result.skin?.id??null,generated:result.skin,reason:result.reason,confidence:result.confidence,basic:!visionBridge})
  }catch{
    if(token===openFileId){
      endScan()
      message(route==='home'?'这张照片没能打开，请换一张 JPG 或 PNG 照片':'没能打开这张照片，已保留上一次的结果')
    }
  }finally{if(token===openFileId)endScan()}
}
