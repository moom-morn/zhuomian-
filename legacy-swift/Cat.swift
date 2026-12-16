import AppKit

// Coordinates in the 180 × 180 drawing are measured from the top left.
func drawPet(in context: CGContext, portrait: CGImage?, time: Double, sleeping: Bool, affection: Double, activity: Activity = .idle, overheated: Bool = false) {
    let ink = NSColor(srgbRed: 0.25, green: 0.15, blue: 0.14, alpha: 1).cgColor
    let ginger = NSColor(srgbRed: 1, green: 0.66, blue: 0.29, alpha: 1).cgColor
    let cream = NSColor(srgbRed: 1, green: 0.97, blue: 0.88, alpha: 1).cgColor
    let pink = NSColor(srgbRed: 1, green: 0.54, blue: 0.54, alpha: 1).cgColor
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.setStrokeColor(ink)
    func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ fill: CGColor, outline: CGFloat = 0) {
        let rect = CGRect(x: x, y: y, width: w, height: h)
        context.setFillColor(fill)
        context.fillEllipse(in: rect)
        if outline > 0 {
            context.setLineWidth(outline)
            context.strokeEllipse(in: rect)
        }
    }
    func arc(_ x: CGFloat, _ y: CGFloat, _ cx: CGFloat, _ cy: CGFloat, _ endX: CGFloat, _ endY: CGFloat, width: CGFloat = 3, color: CGColor? = nil) {
        context.setStrokeColor(color ?? ink)
        context.setLineWidth(width)
        context.move(to: CGPoint(x: x, y: y))
        context.addQuadCurve(to: CGPoint(x: endX, y: endY), control: CGPoint(x: cx, y: cy))
        context.strokePath()
        context.setStrokeColor(ink)
    }
    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ radius: Double, _ color: CGColor) {
        let rect = CGRect(x: x, y: y, width: w, height: h)
        context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.setFillColor(color)
        context.fillPath()
    }
    let mint = NSColor(srgbRed: 0.34, green: 0.81, blue: 0.74, alpha: 1).cgColor
    let blue = NSColor(srgbRed: 0.26, green: 0.70, blue: 1, alpha: 1).cgColor
    let joyful = activity == .success || activity == .commit || affection > 0
    let running = activity == .codex
    let breath = sin(time * (sleeping ? 1.5 : 2.6))
    let lift = joyful || running ? abs(sin(time * 9)) * 8 : 0
    if let portrait {
        let height = sleeping ? 148.0 : 162.0
        let width = height * Double(portrait.width) / Double(portrait.height)
        oval(41, 165, 102, 12, NSColor.black.withAlphaComponent(0.16).cgColor)
        context.saveGState()
        context.translateBy(x: 90, y: 173 + breath * 1.5 - lift)
        context.scaleBy(x: 1, y: -1)
        context.interpolationQuality = .high
        if sleeping { context.setAlpha(0.8) }
        context.draw(portrait, in: CGRect(x: -width / 2, y: 0, width: width, height: height))
        context.restoreGState()
    } else {
        let stripe = NSColor(srgbRed: 0.87, green: 0.39, blue: 0.15, alpha: 1).cgColor
        let wag = sleeping ? 0 : sin(time * 3) * 9
        oval(24, 154, 134, 16, NSColor.black.withAlphaComponent(0.16).cgColor)
        arc(113, 151, 166, 158, 158 + wag, 115 + wag, width: 25)
        arc(113, 151, 166, 158, 158 + wag, 115 + wag, width: 17, color: ginger)
        oval(150 + wag, 107 + wag, 16, 16, cream)
        oval(40, 88, 94, 74, ginger, outline: 4)
        oval(57, 108, 60, 51, cream)
        for x in [51.0, 94.0] {
            let stride = running ? sin(time * 20) * (x < 80 ? 9 : -9) : 0
            oval(x + stride, 144 + stride * 0.6, 29, 19, cream, outline: 3.5)
        }
        arc(55, 119, 87, 137, 119, 119, width: 8, color: pink)
        oval(80, 123, 14, 14, ginger, outline: 2.5)
        oval(85, 130, 4, 4, ink)

        context.saveGState()
        let bounce = affection > 0 ? 7 * abs(sin(affection * .pi * 2)) : 0
        context.translateBy(x: 0, y: breath * 2 + (sleeping ? 14 : 0) - bounce - lift)
        if activity == .failure { context.translateBy(x: 0, y: 6) }
        let head = CGMutablePath()
        head.move(to: CGPoint(x: 30, y: 71))
        head.addQuadCurve(to: CGPoint(x: 37, y: 28), control: CGPoint(x: 29, y: 40))
        head.addQuadCurve(to: CGPoint(x: 65, y: 44), control: CGPoint(x: 42, y: 20))
        head.addQuadCurve(to: CGPoint(x: 109, y: 44), control: CGPoint(x: 87, y: 38))
        head.addQuadCurve(to: CGPoint(x: 137, y: 28), control: CGPoint(x: 132, y: 20))
        head.addQuadCurve(to: CGPoint(x: 144, y: 71), control: CGPoint(x: 145, y: 40))
        head.addCurve(to: CGPoint(x: 87, y: 124), control1: CGPoint(x: 163, y: 108), control2: CGPoint(x: 133, y: 124))
        head.addCurve(to: CGPoint(x: 30, y: 71), control1: CGPoint(x: 41, y: 124), control2: CGPoint(x: 11, y: 108))
        head.closeSubpath()
        context.saveGState()
        context.addPath(head)
        context.clip()
        context.setFillColor(ginger)
        context.fill(CGRect(x: 0, y: 0, width: 180, height: 180))
        oval(21, 79, 132, 55, cream)
        oval(74, 66, 26, 43, cream)
        for x in [73.0, 87, 101] {
            oval(x - 4, 34, 8, x == 87 ? 24 : 19, stripe)
        }
        context.restoreGState()
        context.setLineWidth(4)
        context.addPath(head)
        context.strokePath()
        for side in [-1.0, 1.0] {
            context.saveGState()
            context.translateBy(x: 87, y: 0)
            context.scaleBy(x: side, y: 1)
            arc(36, 49, 48, 32, 47, 56, width: 7, color: pink)
            oval(29, 91, 17, 9, pink)
            if activity == .failure {
                arc(13, 68, 21, 75, 31, 73)
                oval(15, 78, 16, 18, ink)
                oval(18, 80, 7, 7, cream)
                oval(22, 92, 7, 9, blue)
                arc(0, 97, 6, 97, 10, 102)
            } else {
                if sleeping || joyful || time.truncatingRemainder(dividingBy: 4.2) < 0.17 {
                    arc(16, 83, 23, joyful ? 73 : 90, 30, 83, width: 4)
                } else {
                    oval(16, 73, 14, 18, ink)
                    oval(19, 75, 5, 5, cream)
                }
                arc(0, 93, 5, 101, 11, 94)
            }
            arc(51, 93, 60, 92, 68, 90, width: 2.5)
            arc(51, 100, 60, 101, 66, 104, width: 2.5)
            context.restoreGState()
        }
        oval(83, 87, 8, 6, ink)
        context.restoreGState()
    }
    if affection > 0 {
        let y = 7 + 13 * affection
        arc(145, y, 150, y + 6, 155, y, width: 10, color: pink)
    } else if sleeping {
        for (x, y) in [(145.0, 25.0), (158.0, 9.0)] {
            context.setLineWidth(3)
            context.strokeLineSegments(between: [.init(x: x, y: y), .init(x: x+9, y: y), .init(x: x+9, y: y), .init(x: x, y: y+10), .init(x: x, y: y+10), .init(x: x+9, y: y+10)])
        }
    }

    switch activity {
    case .typing:
        box(23, 142, 128, 32, 9, ink)
        for row in 0..<3 {
            for column in 0..<10 {
                let lit = column == Int(time * 12) % 10
                box(Double(29 + column * 12), Double(147 + row * 8), 9, 6, 2, lit ? pink : cream)
            }
        }
        if portrait == nil {
            let tap = sin(time * 23) * 6
            oval(46, 130 + tap, 30, 21, cream, outline: 3)
            oval(98, 130 - tap, 30, 21, cream, outline: 3)
        }
    case .failure where portrait != nil:
        oval(126, 116, 40, 40, pink, outline: 3)
        arc(137, 127, 146, 136, 155, 145, width: 4)
        arc(155, 127, 146, 136, 137, 145, width: 4)
    case .building:
        box(31, 115, 112, 49, 7, ink)
        box(37, 121, 100, 36, 4, mint)
        box(20, 162, 134, 7, 3, ink)
        arc(49, 129, 54, 132, 58, 135)
        arc(58, 135, 54, 138, 49, 141)
        box(63, 139, 10, 3, 1, ink)
        box(48, 148, 78 * time.truncatingRemainder(dividingBy: 2) / 2, 4, 2, ink)
    case .success, .commit:
        for i in 0..<30 {
            let x = Double(i * 47 % 171) + 4
            let y = (Double(i * 71) + time * 80).truncatingRemainder(dividingBy: 168) + 4
            if y < 50 || x < 32 || x > 143 || y > 126 {
                box(x, y, 5, 9, 2, [pink, mint, ginger, blue][i % 4])
            }
        }
        if activity == .success {
            oval(111, 120, 42, 42, mint, outline: 3)
            arc(121, 141, 125, 145, 129, 149, width: 5)
            arc(129, 149, 137, 141, 144, 133, width: 5)
        }
    case .rest:
        oval(119, 128, 29, 23, mint, outline: 3)
        oval(124, 133, 17, 13, cream)
        box(80, 122, 51, 42, 10, ink)
        box(83, 125, 45, 36, 8, mint)
        oval(89, 128, 33, 7, cream)
        oval(99, 140, 12, 14, blue)
    default: break
    }
    if activity == .hot || overheated {
        for i in 0..<5 {
            let x = [18.0, 46, 118, 143, 157][i]
            let y = (time * 60 + Double(i * 29)).truncatingRemainder(dividingBy: 51) + 12
            oval(x, y, 10, 15, blue)
            oval(x + 2, y + 4, 3, 6, cream)
        }
    }
}
