// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import AppKit

// This is the entire persisted format. Never pass a photo, URL, scan packet or
// editor history through to UserDefaults. Unknown JSON fields are discarded.
private struct CoatDesign: Codable {
    struct Tint: Codable {
        let value: Int
        init(from decoder: Decoder) throws {
            let v = try decoder.singleValueContainer()
            let hex = try v.decode(String.self)
            guard hex.utf8.count == 7, hex.first == "#", hex.dropFirst().allSatisfy(\.isHexDigit),
                  let n = Int(hex.dropFirst(), radix: 16) else {
                throw DecodingError.dataCorruptedError(in: v, debugDescription: "Expected #RRGGBB")
            }
            value = n
        }
        func encode(to encoder: Encoder) throws {
            var v = encoder.singleValueContainer()
            try v.encode(String(format: "#%06X", value))
        }
    }
    struct Mark: Codable {
        let shape, `where`: String
        let x, y, r: CGFloat
        let c: Tint
    }
    struct Feature: Codable {
        let on: Bool
        let color: Tint
        let mask: Int?
        let cut: String?
        let compact: Bool?
    }
    let id: Int
    let base, eye: Tint
    let el, er, earBase, tail, tip, point, originalBase: Tint?
    let striped, detail: Bool?
    let photoType: String?
    let marks: [Mark]
    let features: [String: Feature]?

    var valid: Bool {
        guard (0...7).contains(id), marks.count <= 6 else { return false }
        if let photoType, !["黑猫","白猫","橘虎斑","橘白猫","蓝灰猫","狸花猫","黑白猫",
                           "重点色","玳瑁","三花猫","黑猫 · 白胸"].contains(photoType) { return false }
        for m in marks {
            guard ["body","face"].contains(m.where), ["cloud","round","heart","puff"].contains(m.shape),
                  abs(m.x) <= 40, abs(m.y) <= 40, m.r > 0, m.r <= 24 else { return false }
        }
        for (name, f) in features ?? [:] {
            guard ["forehead","bridge","chin","chest","belly","socks"].contains(name),
                  f.cut == nil || f.cut == "toe" || f.cut == "sock",
                  (0...15).contains(f.mask ?? 0) else { return false }
            if name == "socks" && (f.cut == nil || f.mask == nil) { return false }
        }
        return true
    }
}

private func tint(_ base: Int, _ other: Int, _ amount: CGFloat) -> Int {
    func channel(_ shift: Int) -> Int {
        Int(mix(F((base >> shift) & 255), F((other >> shift) & 255), amount).rounded()) << shift
    }
    return channel(16) | channel(8) | channel(0)
}

private func brightness(_ hex: Int) -> Int {
    (299 * (hex >> 16) + 587 * ((hex >> 8) & 255) + 114 * (hex & 255)) / 1000
}

// Compile the drawing once when applying or restoring it. All live views share
// this immutable set of paths, gradients and colours. No WebKit in the draw loop.
final class CustomCoat: Equatable {
    static let key = "customCoat.v1"
    static func == (lhs: CustomCoat, rhs: CustomCoat) -> Bool {
        lhs === rhs || lhs.data == rhs.data
    }
    static func saved(in defaults: UserDefaults) -> CustomCoat? {
        defaults.data(forKey: key).flatMap(CustomCoat.init(data:))
    }
    let data: Data
    let paint: FurColors
    let eye, left, right, innerLeft, innerRight: CGColor
    let light: Bool
    private let tail, tip, bib: CGColor
    private let tabby, dense, cheek, compact: Bool
    private let feet: Int
    private let sockPath: CGPath
    private let socks: [CGColor]
    private let belly, bridge, chin, forehead: CGColor?
    private let chest, point: CGGradient?
    private let fur: CGGradient
    private var faceMarks = [(CGPath, CGColor)]()
    private var bodyMarks = [(CGPath, CGColor)]()

    init?(data input: Data) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard input.count <= 16384, let d = try? JSONDecoder().decode(CoatDesign.self, from: input),
              d.valid, let clean = try? encoder.encode(d) else { return nil }
        data = clean
        let base = d.base.value, dark = brightness(base) < 89
        let stripe = d.id == 6 ? tint(base, 0x261919, 0.68) : tint(base, 0x642307, 0.44)
        let shadow = dark ? 0x000006 : 0x452f37
        light = brightness(base) > 178
        paint = FurColors(base, base, stripe, tint(base, shadow, dark ? 0.04 : 0.065),
                          tint(base, shadow, dark ? 0.22 : 0.255), 0xf39e98,
                          brightness(base) > 194 ? 0x8f8178 : 0xfffdf7)
        eye = color(d.eye.value)
        let l = d.el?.value ?? d.earBase?.value ?? base
        let r = d.er?.value ?? d.earBase?.value ?? base
        left = color(l); right = color(r)
        innerLeft = color(tint(l, 0xf39e98, brightness(l) < 65 ? 0.30 : 0.80))
        innerRight = color(tint(r, 0xf39e98, brightness(r) < 65 ? 0.30 : 0.80))
        tail = color(d.tail?.value ?? base)
        tip = color(d.tip?.value ?? d.tail?.value ?? base)
        tabby = d.striped ?? (d.id == 1 || d.id == 6)
        dense = d.detail == true
        cheek = d.id == 6 || dense
        bib = color(tint(base, 0xfff9eb, 0.59))
        let active = d.features?.filter { $0.value.on } ?? [:]
        let sock = active["socks"]
        feet = sock?.mask ?? 0
        sockPath = sock?.cut == "toe" ? CoatPaths.toe : CoatPaths.sock
        socks = (0...8).map { color(tint(sock?.color.value ?? base, 0x66535b, 0.025 + 0.14 * F($0)/8)) }
        forehead = active["forehead"].map { color($0.color.value) }
        bridge = active["bridge"].map { color($0.color.value) }
        chin = active["chin"].map { color($0.color.value) }
        belly = active["belly"].map { color(tint($0.color.value, 0x685557, 0.09)) }
        compact = active["chest"]?.compact == true
        func gradient(_ a: CGColor, _ b: CGColor, _ c: CGColor, _ stop: F) -> CGGradient {
            CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                       colors: [a,b,c] as CFArray, locations: [0,stop,1])!
        }
        fur = gradient(color(tint(base, 0xfffaf2, dark ? 0.054 : 0.27)), color(base),
                       color(tint(base, 0x724e55, dark ? 0.035 : 0.078)), 0.68)
        chest = active["chest"].map {
            let tone = $0.color.value
            return gradient(color(tint(tone, 0x73584c, 0.12)), color(tone), color(tint(tone, 0x756251, 0.035)), 0.48)
        }
        point = d.id == 7 ? gradient(color(d.point?.value ?? 0x5b413b),
                color(d.point.map { tint($0.value, base, 0.22) } ?? 0x7e6058), color(base, 0), 0.58) : nil
        for m in d.marks {
            let path: CGPath
            switch m.shape {
            case "round": path = CoatPaths.round
            case "heart": path = CoatPaths.heart
            case "puff": path = CoatPaths.puff
            default: path = CoatPaths.cloud
            }
            var transform = CGAffineTransform(translationX: m.x, y: m.y).scaledBy(x: m.r, y: m.r)
            guard let stamp = path.copy(using: &transform) else { return nil }
            let mark = (stamp, color(m.c.value))
            if m.where == "face" { faceMarks.append(mark) } else { bodyMarks.append(mark) }
        }
    }

    func tailColor(_ t: F) -> CGColor {
        if t > 0.76 { return tip }
        if tabby && ((t > 0.50 && t < 0.59) || (t > 0.26 && t < 0.36)) { return paint.marking }
        return tail
    }

    // The editor lists feet in its standing pose's paint order. Use anatomical
    // indices (not depth order) on the desktop: the latter reverse on turns.
    func sock(_ index: Int, _ depth: F) -> CGColor? {
        guard feet != 0, feet & (1 << [2,0,3,1][index]) != 0 else { return nil }
        return socks[Int((unit(depth)*8).rounded())]
    }
    func cuff(_ c: CGContext, _ clip: CGPath, _ toe: CGPoint, _ tone: CGColor) {
        c.saveGState(); defer { c.restoreGState() }
        c.addPath(clip); c.clip()
        c.translateBy(x: toe.x, y: toe.y)
        fill(c, sockPath, tone)
    }
    private func fill(_ c: CGContext, _ path: CGPath, _ tone: CGColor) {
        c.addPath(path); c.setFillColor(tone); c.fillPath()
    }
    private func shade(_ c: CGContext) {
        c.drawLinearGradient(fur, start: pt(0,-14.95), end: pt(0,12.65),
                             options: [.drawsBeforeStartLocation,.drawsAfterEndLocation])
    }

    func flank(_ c: CGContext, clip: CGPath, hip: CGPoint, chest shoulder: CGPoint, sit: F) {
        c.saveGState(); defer { c.restoreGState() }
        c.addPath(clip); c.clip()
        shade(c)
        let dx = shoulder.x - hip.x, dy = shoulder.y - hip.y
        let length = max(hypot(dx,dy), 0.1)
        // Map from the same hip-to-shoulder frame as the editor. Compress
        // across the back when seen head on; keep the belly facing down.
        let side = min(1, abs(dx)/max(1,0.72*length))
        let sign: F = dx < 0 ? -1 : 1
        c.saveGState()
        c.translateBy(x: (hip.x + shoulder.x)/2, y: (hip.y + shoulder.y)/2)
        c.rotate(by: atan2(dy,dx))
        c.scaleBy(x: max(0.45, min(1.2, length/mix(20.87,15.60,sit))), y: sign * max(0.08, side))
        if tabby {
            oval(c,0,12,42,13.4,bib)
            let offsets: [F] = dense ? [-12,-7.6,-3.2,1.2,5.6] : [-10,2]
            for x in offsets {
                c.saveGState(); c.translateBy(x:x,y:-12); c.scaleBy(x:dense ? 0.72:1,y:1)
                fill(c,CoatPaths.tabby,paint.marking); c.restoreGState()
            }
        }
        for (path, tone) in bodyMarks { fill(c,path,tone) }
        if let belly { fill(c,CoatPaths.tummy,belly) }
        c.restoreGState()
        if let chest {
            let seated = sit > 0.5
            let x: F = seated ? 4.5 : 9.27, y: F = seated ? 2.2 : 5.53
            c.translateBy(x:shoulder.x,y:shoulder.y)
            c.scaleBy(x:sign,y:1)
            c.translateBy(x:-x,y:-y)
            if compact {
                let u: F = seated ? 8 : 12, v: F = seated ? 3 : 6
                c.translateBy(x:u,y:v); c.scaleBy(x:0.54,y:0.63); c.translateBy(x:-u,y:-v)
            }
            c.addPath(seated ? CoatPaths.bibSit : CoatPaths.bibStand); c.clip()
            c.drawLinearGradient(chest,start:pt(0,seated ? -1:3),end:pt(0,seated ? 12:14),
                                 options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        }
    }

    func mask(_ c: CGContext, side a: F, front b: F, y: F) {
        c.saveGState(); defer { c.restoreGState() }
        c.addEllipse(in:CGRect(x:-15.4,y:-13.05,width:30.8,height:26.1)); c.clip()
        shade(c)
        if tabby {
            let n = dense ? 2 : 1
            for j in -n...n {
                c.saveGState()
                c.translateBy(x:(dense ? 3.4 : 5)*F(j)+3*a,y:-13); c.rotate(by:0.13*F(j))
                c.scaleBy(x:dense ? 0.6 : 1,y:j == 0 ? 1 : 0.83)
                fill(c,CoatPaths.brow,paint.marking); c.restoreGState()
            }
        }
        guard b > -0.28 else { return }
        c.setAlpha(ease((b+0.28)*2.5))
        if tabby {
            oval(c,a*9,y+6.1,16.3,8.8,bib)
            if cheek {
                for dir: F in [-1,1] {
                    for h: F in [-1,2] {
                        c.saveGState(); c.scaleBy(x:dir,y:1); c.translateBy(x:10.8,y:h); c.rotate(by:-0.25)
                        fill(c,CoatPaths.cheek,paint.marking); c.restoreGState()
                    }
                }
            }
        }
        if let point {
            let center = pt(5.3*a,4)
            c.drawRadialGradient(point,startCenter:center,startRadius:4,endCenter:center,endRadius:15,
                                 options:.drawsBeforeStartLocation)
        }
        c.saveGState()
        c.translateBy(x:5.3*a,y:0); c.scaleBy(x:0.65+0.35*b,y:1)
        for (path,tone) in faceMarks { fill(c,path,tone) }
        c.restoreGState()
        c.translateBy(x:10.1*a,y:0); c.scaleBy(x:0.5+0.5*b,y:1)
        if let forehead {
            c.saveGState()
            if bridge != nil { c.translateBy(x:0,y:-5.21); c.scaleBy(x:0.76,y:0.62) }
            fill(c,CoatPaths.forehead,forehead); c.restoreGState()
        }
        if let bridge { fill(c,CoatPaths.bridge,bridge) }
        if let chin { fill(c,CoatPaths.chin,chin) }
    }
}
