// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import Foundation
import CoreGraphics
import ImageIO
import Vision
import UniformTypeIdentifiers

enum ScanError: Error { case unreadable }
typealias Packet = [String:Any]

enum PetScan {
    static let space = CGColorSpace(name: CGColorSpace.sRGB)!
    static func decode(_ data:Data) throws -> CGImage {
        guard !data.isEmpty, data.count <= 36*1024*1024,
              let src=CGImageSourceCreateWithData(data as CFData,nil),
              let type=CGImageSourceGetType(src), UTType(type as String)?.conforms(to:.image)==true,
              let p=CGImageSourceCopyPropertiesAtIndex(src,0,nil) as? [CFString:Any],
              let w=p[kCGImagePropertyPixelWidth] as? Int,let h=p[kCGImagePropertyPixelHeight] as? Int,
              w>0,h>0, w<=50000,h<=50000,w*h<150000000 else {throw ScanError.unreadable}
        let opts=[kCGImageSourceCreateThumbnailFromImageAlways:true,
                  kCGImageSourceThumbnailMaxPixelSize:1280,kCGImageSourceCreateThumbnailWithTransform:true,
                  kCGImageSourceShouldCacheImmediately:true] as [CFString:Any]
        guard let im=CGImageSourceCreateThumbnailAtIndex(src,0,opts as CFDictionary) else {throw ScanError.unreadable}
        return im
    }
    static func preview(_ image:CGImage)->String? {
        let out=NSMutableData()
        guard let dst=CGImageDestinationCreateWithData(out,UTType.jpeg.identifier as CFString,1,nil) else{return nil}
        CGImageDestinationAddImage(dst,image,[kCGImageDestinationLossyCompressionQuality:0.92] as CFDictionary)
        guard CGImageDestinationFinalize(dst) else{return nil}
        return "data:image/jpeg;base64,"+out.base64EncodedString()
    }
    // 分割、姿势和检测框都转换为左上角原点的坐标。网页只接收缩小后的取样图和关键点。
    static func analyze(_ image: CGImage) throws -> Packet {
        guard min(image.width,image.height)>=72 else{return ["reason":"small"]}
        let handler=VNImageRequestHandler(cgImage:image,orientation:.up)
        let cats=VNRecognizeAnimalsRequest(),bodies=VNDetectAnimalBodyPoseRequest()
        try handler.perform([cats,bodies])
        let objects=(cats.results ?? []).filter{($0.labels.first?.confidence ?? 0)>0.31}
        let strong=(bodies.results ?? []).filter{body in
            let ps=(try? body.recognizedPoints(.all)) ?? [:]
            return ps.values.filter{$0.confidence>0.55}.count>=5
        }
        guard objects.count<=1,strong.count<=1 else{return ["reason":"multi"]}
        var pts=[String:[Double]](),score=0
        for b in bodies.results ?? [] {
            var obs=[String:[Double]]()
            for (j,p) in try b.recognizedPoints(.all) where p.confidence>=0.31 {
                let key=j.rawValue.rawValue.replacingOccurrences(of:"animal_joint_",with:"")
                if (0...1).contains(p.location.x),(0...1).contains(p.location.y) {
                    obs[key=="heck" ? "neck":key]=[p.location.x,1-p.location.y,Double(p.confidence)]
                }
            }
            if obs.count>score {score=obs.count;pts=obs}
        }
        let cat=objects.first{$0.labels.first?.identifier.lowercased()=="cat"}
        var box=cat?.boundingBox ?? CGRect(x:0,y:0,width:1,height:1)
        var fallback=false
        if cat==nil {
            if !objects.isEmpty {return ["reason":"none"]}
            let categories=VNClassifyImageRequest()
            try handler.perform([categories])
            let probability=(categories.results ?? []).filter{["cat","kitten","adult_cat"].contains($0.identifier.lowercased())}.map(\.confidence).max() ?? 0
            // 只有分类也支持为猫时才补一次镜像检测，所有坐标还原到原照。原图分割与颜色不翻转。
            if probability>0.46 {
                let flip=VNImageRequestHandler(cgImage:image,orientation:.upMirrored)
                let a=VNRecognizeAnimalsRequest(),b=VNDetectAnimalBodyPoseRequest()
                try flip.perform([a,b])
                let animals=(a.results ?? []).filter{($0.labels.first?.confidence ?? 0)>0.31}
                guard animals.count<=1 else{return ["reason":"multi"]}
                if let single=animals.first,single.labels.first?.identifier.lowercased()=="cat" {
                    box=single.boundingBox;box.origin.x=1-box.maxX
                    if let body=b.results?.first {
                        for (j,p) in try body.recognizedPoints(.all) where p.confidence>0.40 {
                            let key=j.rawValue.rawValue.replacingOccurrences(of:"animal_joint_",with:"")
                                .replacingOccurrences(of:"left_",with:"other_")
                                .replacingOccurrences(of:"right_",with:"left_")
                                .replacingOccurrences(of:"other_",with:"right_")
                            if pts[key]==nil, (0...1).contains(p.location.x),(0...1).contains(p.location.y) {
                                pts[key=="heck" ? "neck":key]=[1-p.location.x,1-p.location.y,Double(p.confidence)]
                            }
                        }
                    }
                }
            }
            let face=["nose","left_eye","right_eye","left_ear_middle","right_ear_middle"].filter{(pts[$0]?[2] ?? 0)>0.65}.count
            guard (probability>0.46 && pts.count>=3) || probability>0.76 || (face>=4 && probability>0.16) else{return ["reason":"none"]}
            fallback=true
        }
        guard box.width*box.height>=0.025 else{return ["reason":"small"]}
        // 脸贴近边界时给姿势检测单独增加留白。颜色仍只从原始前景读取。
        if ["left_eye","right_eye","nose"].contains(where:{(pts[$0]?[2] ?? 0)<0.6}),
           let extra=try? paddedFace(image) {
            for (k,p) in extra where (pts[k] == nil || k.contains("eye") || k.contains("ear") || k=="nose"){
                pts[k]=p
            }
        }
        box.origin.y=1-box.maxY
        let fg=VNGenerateForegroundInstanceMaskRequest()
        try handler.perform([fg])
        guard let obs=fg.results?.first,!obs.allInstances.isEmpty else{return ["reason":"mask"]}
        let scale=min(1.0,280.0/Double(max(image.width,image.height)))
        let w=Int((Double(image.width)*scale).rounded()),h=Int((Double(image.height)*scale).rounded())
        guard min(w,h)>16 else{return ["reason":"small"]}
        var pixels=[UInt8](repeating:0,count:w*h*4)
        try pixels.withUnsafeMutableBytes{ buf in
            guard let ctx=CGContext(data:buf.baseAddress,width:w,height:h,bitsPerComponent:8,bytesPerRow:4*w,
                            space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else{throw ScanError.unreadable}
            ctx.interpolationQuality = .high
            ctx.draw(image,in:CGRect(x:0,y:0,width:w,height:h))
        }
        var best=[UInt8](),rank = -1.0
        let anchors=pts.values.filter{$0[2]>=0.52}
        for id in obs.allInstances.prefix(10) {
            let b=try obs.generateScaledMaskForImage(forInstances:IndexSet(integer:id),from:handler)
            guard let mask=reduce(b,w,h) else{continue}
            var intersection=0,union=0,area=0
            for i in 0..<(w*h) {
                let inside=box.contains(CGPoint(x:(Double(i%w)+0.5)/Double(w),y:(Double(i/w)+0.5)/Double(h)))
                let on=mask[i]>152
                if on {area+=1}
                if on && inside {intersection+=1}
                if on || inside {union+=1}
            }
            let overlap=Double(intersection)/Double(max(1,union))
            let hits=anchors.filter{mask[min(h-1,Int($0[1]*Double(h)))*w + min(w-1,Int($0[0]*Double(w)))]>104}.count
            let support=Double(hits)/Double(max(1,anchors.count))
            guard area>530, overlap>(fallback ? 0.065:0.15), anchors.count<3 || support>=0.40 else{continue}
            if overlap+support>rank{rank=overlap+support;best=mask}
        }
        guard !best.isEmpty else{return ["reason":"mask"]}
        for i in 0..<(w*h){pixels[i*4+3]=min(pixels[i*4+3],best[i])}
        return ["w":w,"h":h,"points":pts,"fallback":fallback,"matte":Data(pixels).base64EncodedString()]
    }

    private static func paddedFace(_ image:CGImage)throws->[String:[Double]]? {
        let side=760
        guard let ctx=CGContext(data:nil,width:side,height:side,bitsPerComponent:8,bytesPerRow:side*4,
                space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else{return nil}
        ctx.setFillColor(gray:0.68,alpha:1)
        ctx.fill(CGRect(x:0,y:0,width:side,height:side))
        let size=Double(side),scale=size*0.7/Double(max(image.width,image.height))
        let w=Double(image.width)*scale,h=Double(image.height)*scale
        ctx.draw(image,in:CGRect(x:(size-w)*0.5,y:(size-h)*0.5,width:w,height:h))
        guard let im=ctx.makeImage() else{return nil}
        let handler=VNImageRequestHandler(cgImage:im,orientation:.up)
        let pose=VNDetectAnimalBodyPoseRequest()
        try handler.perform([pose])
        guard pose.results?.count==1,let observation=pose.results?.first else{return nil}
        var result=[String:[Double]]()
        for (joint,p) in try observation.recognizedPoints(.all) where p.confidence>=0.54 {
            let name=joint.rawValue.rawValue.replacingOccurrences(of:"animal_joint_",with:"")
            let x=(p.location.x-0.5)*size/w+0.5,y=(0.5-p.location.y)*size/h+0.5
            if (0...1).contains(x),(0...1).contains(y) {result[name=="heck" ? "neck":name]=[x,y,Double(p.confidence)]}
        }
        guard ["left_eye","right_eye","nose"].allSatisfy({(result[$0]?[2] ?? 0)>0.74}) else{return nil}
        return result
    }
    private static func reduce(_ buf:CVPixelBuffer,_ w:Int,_ h:Int)->[UInt8]? {
        let fmt=CVPixelBufferGetPixelFormatType(buf)
        guard (fmt==kCVPixelFormatType_OneComponent8 || fmt==kCVPixelFormatType_OneComponent32Float),
              CVPixelBufferLockBaseAddress(buf,.readOnly)==kCVReturnSuccess else{return nil}
        defer{CVPixelBufferUnlockBaseAddress(buf,.readOnly)}
        guard let base=CVPixelBufferGetBaseAddress(buf) else{return nil}
        let stride=CVPixelBufferGetBytesPerRow(buf),bw=CVPixelBufferGetWidth(buf),bh=CVPixelBufferGetHeight(buf)
        var tmp=[UInt8](repeating:0,count:w*h)
        for y in 0..<h {
            let ptr=base.advanced(by:stride*((2*y+1)*bh/(2*h)))
            for x in 0..<w {
                let i=(2*x+1)*bw/(2*w)
                if fmt==kCVPixelFormatType_OneComponent8{tmp[y*w+x]=ptr.assumingMemoryBound(to:UInt8.self)[i]}
                else{tmp[y*w+x]=UInt8(clamping:Int((min(1,max(0,ptr.assumingMemoryBound(to:Float.self)[i]))*255).rounded()))}
            }
        }
        return tmp
    }
    static func scan(_ bytes:Data,withPhoto:Bool=true) throws -> Packet {
        let image=try decode(bytes)
        var result:Packet
        do {result=try analyze(image)} catch {result=["reason":"unavailable"]}
        if withPhoto{result["src"]=preview(image)}
        return result
    }
}
