import AppKit

struct Artwork {
    static let size = CGSize(width: 160, height: 168)
    private static let ink = NSColor(srgbRed: 0.15, green: 0.20, blue: 0.32, alpha: 1)

    static func color(_ hex: String) -> NSColor {
        let value = Int(hex, radix: 16) ?? 0x62B8CE
        return NSColor(srgbRed: Double(value >> 16) / 255, green: Double((value >> 8) & 255) / 255,
                       blue: Double(value & 255) / 255, alpha: 1)
    }

    static func rounded(_ rect: CGRect, radius: CGFloat, color: NSColor) {
        color.setFill()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
    }

    private static func ellipse(_ rect: CGRect, _ color: NSColor) {
        color.setFill()
        NSBezierPath(ovalIn: rect).fill()
    }

    private static func line(_ from: CGPoint, _ to: CGPoint, width: CGFloat, color: NSColor) {
        let path = NSBezierPath()
        path.move(to: from)
        path.line(to: to)
        path.lineWidth = width
        path.lineCapStyle = .round
        color.setStroke()
        path.stroke()
    }

    static func lift(_ motion: String, _ phase: Double) -> CGFloat {
        motion == "jump" ? max(0, sin(phase * .pi)) * 28 : motion == "run" ? abs(sin(phase * .pi * 2)) * 6 : 0
    }

    private static func bodyScale(_ motion: String, _ phase: Double) -> CGFloat {
        switch motion {
        case "idle", "sleep": return 1 + sin(phase * .pi * 2) * 0.017
        case "stretch": return 1 + sin(phase * .pi) * 0.045
        default: return 1
        }
    }

    private static func torso() -> NSBezierPath {
        let body = NSBezierPath()
        body.move(to: CGPoint(x: 80, y: 127))
        body.curve(to: CGPoint(x: 128, y: 64), controlPoint1: CGPoint(x: 110, y: 112), controlPoint2: CGPoint(x: 129, y: 90))
        body.curve(to: CGPoint(x: 80, y: 24), controlPoint1: CGPoint(x: 128, y: 42), controlPoint2: CGPoint(x: 105, y: 23))
        body.curve(to: CGPoint(x: 32, y: 64), controlPoint1: CGPoint(x: 53, y: 23), controlPoint2: CGPoint(x: 32, y: 43))
        body.curve(to: CGPoint(x: 80, y: 127), controlPoint1: CGPoint(x: 31, y: 90), controlPoint2: CGPoint(x: 50, y: 111))
        body.close()
        return body
    }

    static func hit(_ point: CGPoint, motion: String, phase: Double, mirror: Bool) -> Bool {
        let scale = bodyScale(motion, phase)
        let y = (point.y - lift(motion, phase) - 17) / scale + 17
        let p = CGPoint(x: mirror ? size.width - point.x : point.x, y: y)
        return torso().contains(p)
            || NSBezierPath(ovalIn: CGRect(x: 45, y: 15, width: 31, height: 24)).contains(p)
            || NSBezierPath(ovalIn: CGRect(x: 85, y: 15, width: 31, height: 24)).contains(p)
            || (motion == "sip" && CGRect(x: 99, y: 34, width: 24, height: 24).contains(p))
            || (motion == "wave" && CGRect(x: 117, y: 56, width: 23, height: 29).contains(p))
    }

    static func draw(in rect: CGRect, outfit: PetManifest.Outfit, motion: String, phase: Double, mirror: Bool) {
        NSGraphicsContext.saveGraphicsState()
        let transform = NSAffineTransform()
        transform.translateX(by: mirror ? rect.maxX : rect.minX, yBy: rect.minY)
        transform.scaleX(by: (mirror ? -1 : 1) * rect.width / size.width, yBy: rect.height / size.height)
        let scale = bodyScale(motion, phase)
        transform.translateX(by: 0, yBy: lift(motion, phase) + 17 * (1 - scale))
        transform.scaleX(by: 1, yBy: scale)
        transform.concat()

        let garment = color(outfit.color)
        let blue = color("62B8CE")
        let foot = color("538CA6")
        let run = motion == "run" ? sin(phase * .pi * 2) * 5 : 0
        ellipse(CGRect(x: 48, y: 17 + run, width: 29, height: 21), foot)
        ellipse(CGRect(x: 84, y: 17 - run, width: 29, height: 21), foot)
        let body = torso()
        NSGradient(starting: color("4487A6"), ending: color("ABEBE9"))?.draw(in: body, angle: 105)
        ellipse(CGRect(x: 69, y: 101, width: 7, height: 8), color("E0FFFF"))
        ellipse(CGRect(x: 58, y: 92, width: 4, height: 4), color("E0FFFF"))

        if outfit.garment == "coat" {
            NSGraphicsContext.saveGraphicsState()
            body.addClip()
            rounded(CGRect(x: 27, y: 23, width: 106, height: 31), radius: 10, color: garment)
            line(CGPoint(x: 80, y: 25), CGPoint(x: 80, y: 51), width: 1.8, color: ink.withAlphaComponent(0.36))
            ellipse(CGRect(x: 73, y: 36, width: 3.6, height: 3.6), color("E8D7AD"))
            NSGraphicsContext.restoreGraphicsState()
        } else if outfit.garment == "scarf" {
            let swing = sin(phase * .pi * 2) * 5
            line(CGPoint(x: 107, y: 48), CGPoint(x: 119 + swing, y: 30), width: 10, color: garment)
            rounded(CGRect(x: 47, y: 40, width: 68, height: 12), radius: 6, color: garment)
            ellipse(CGRect(x: 101, y: 37, width: 15, height: 15), garment)
        }

        let closed = motion == "sleep" || (motion == "blink" && phase > 0.16 && phase < 0.73)
        for eye: CGFloat in [65, 94] {
            if closed {
                line(CGPoint(x: eye, y: 70), CGPoint(x: eye + 5, y: 68), width: 2.4, color: ink)
                line(CGPoint(x: eye + 5, y: 68), CGPoint(x: eye + 10, y: 70), width: 2.4, color: ink)
            } else {
                ellipse(CGRect(x: eye, y: 65, width: 9, height: 13), ink)
                ellipse(CGRect(x: eye + 2, y: 72, width: 2.7, height: 2.7), .white)
            }
        }
        ellipse(CGRect(x: 54, y: 62, width: 8, height: 3), color("FFAABA").withAlphaComponent(0.75))
        ellipse(CGRect(x: 104, y: 62, width: 8, height: 3), color("FFAABA").withAlphaComponent(0.75))
        let smile = NSBezierPath()
        smile.move(to: CGPoint(x: 77, y: 63))
        smile.curve(to: CGPoint(x: 86, y: 63), controlPoint1: CGPoint(x: 80, y: 58), controlPoint2: CGPoint(x: 84, y: 59))
        smile.lineWidth = 1.8
        smile.lineCapStyle = .round
        ink.setStroke()
        smile.stroke()

        if motion == "wave" || motion == "stretch" {
            let arm = motion == "wave" ? sin(phase * .pi * 6) * 8 : sin(phase * .pi) * 17
            line(CGPoint(x: 120, y: 53), CGPoint(x: 132, y: 67 + arm), width: 10, color: blue)
            if motion == "stretch" {
                line(CGPoint(x: 40, y: 53), CGPoint(x: 27, y: 67 + arm), width: 10, color: blue)
            }
        }
        if motion == "sip" {
            let y = 38 + max(0, sin(phase * .pi * 2)) * 15
            rounded(CGRect(x: 102, y: y, width: 20, height: 16), radius: 4, color: color("F7D29A"))
            ellipse(CGRect(x: 103, y: y + 12, width: 17, height: 4), color("9A614C"))
            ellipse(CGRect(x: 97, y: y + 1, width: 8, height: 8), blue)
        }
        if motion == "sleep" {
            let bubble = 4 + sin(phase * .pi * 2) * 1.5
            ellipse(CGRect(x: 93, y: 57, width: bubble * 2, height: bubble * 2), color("E0FFFF").withAlphaComponent(0.68))
        }
        NSGraphicsContext.restoreGraphicsState()
    }
}

final class SpriteFrames {
    struct Frame {
        let image: NSImage
        let bitmap: NSBitmapImageRep

        func hit(_ point: CGPoint) -> Bool {
            let size = Artwork.size
            guard CGRect(origin: .zero, size: size).contains(point) else { return false }
            let x = Int(point.x * CGFloat(bitmap.pixelsWide) / size.width)
            let y = bitmap.pixelsHigh - 1 - Int(point.y * CGFloat(bitmap.pixelsHigh) / size.height)
            return (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.10
        }
    }

    private let frames: [String: Frame]

    init(manifest: PetManifest, resources: URL) throws {
        let paths = Set(manifest.actions.flatMap { ($0.frames ?? [:]).values.flatMap { $0 } })
        var loaded = [String: Frame]()
        for path in paths {
            let url = resources.appendingPathComponent(path)
            guard url.resolvingSymlinksInPath().path.hasPrefix(resources.resolvingSymlinksInPath().path + "/"),
                  let data = try? Data(contentsOf: url),
                  let bitmap = NSBitmapImageRep(data: data),
                  bitmap.hasAlpha, bitmap.pixelsWide == 160, bitmap.pixelsHigh == 168,
                  let image = NSImage(data: data) else {
                throw PetManifest.Invalid.manifest("expected a transparent 160×168 PNG at " + path)
            }
            loaded[path] = Frame(image: image, bitmap: bitmap)
        }
        frames = loaded
    }

    func frame(for action: PetManifest.Action, outfit: String, phase: Double) -> Frame? {
        guard let sequence = action.frames?[outfit] else { return nil }
        return frames[sequence[min(sequence.count - 1, Int(phase * Double(sequence.count)))]]
    }
}
