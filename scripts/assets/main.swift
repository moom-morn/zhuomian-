import AppKit

let frames = URL(fileURLWithPath: ".local/frames", isDirectory: true)
try FileManager.default.createDirectory(at: frames, withIntermediateDirectories: true)
guard let portrait = NSImage(contentsOfFile: "Portrait.png")?.cgImage(
    forProposedRect: nil, context: nil, hints: nil
) else {
    fatalError("请在含有 Portrait.png 的仓库根目录运行")
}

for skin in ["cat", "photo"] {
    for name in Activity.allCases.map(\.rawValue) + ["sleep", "love"] {
        for index in 0..<40 {
            try autoreleasepool {
                guard let bitmap = NSBitmapImageRep(
                    bitmapDataPlanes: nil, pixelsWide: 360, pixelsHigh: 360,
                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                    isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
                ), let context = NSGraphicsContext(bitmapImageRep: bitmap)?.cgContext else {
                    fatalError("无法创建绘图上下文")
                }
                context.translateBy(x: 0, y: 360)
                context.scaleBy(x: 2, y: -2)
                let time = Double(index) / 20
                drawPet(
                    in: context, portrait: skin == "cat" ? nil : portrait, time: time,
                    sleeping: name == "sleep", affection: name == "love" ? 1 - time / 2 : 0,
                    activity: Activity(rawValue: name) ?? .idle
                )
                let output = frames.appendingPathComponent("\(skin)-\(name)-\(index).png")
                guard let data = bitmap.representation(using: .png, properties: [:]) else {
                    fatalError("无法编码 \(output.lastPathComponent)")
                }
                try data.write(to: output)
            }
        }
    }
}
