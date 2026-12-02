import UIKit

private func ink(_ rgb: UInt32) -> UIColor {
    UIColor(red: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: 1)
}

enum StageArt {
    static let size = CGSize(width: 960, height: 540)
    static let dark = ink(0x241322)
    static let setNames = ["Amber grove", "Moon bridge", "Lantern town", "Reed pond", "Cloud stair",
                           "Salt shore", "Cave of echoes", "Firefly garden", "Snow ridge", "Paper library",
                           "Dune arch", "Rain roofs"]

    private struct Puppet {
        let name: String
        let color: UInt32
        let ears: String
        let face: String
        let tail: String
        let body: String
    }

    private static let cast: [Puppet] = [
        .init(name: "Tiger cub", color: 0xf3a24f, ears: "round", face: "stripes", tail: "curl", body: "cat"),
        .init(name: "Rabbit", color: 0xe9a9bd, ears: "long", face: "nose", tail: "puff", body: "pear"),
        .init(name: "Fox", color: 0xe7784e, ears: "point", face: "mask", tail: "brush", body: "cat"),
        .init(name: "Owl", color: 0xb493cf, ears: "tuft", face: "discs", tail: "feather", body: "bird"),
        .init(name: "Panda", color: 0xeee4cc, ears: "round", face: "patches", tail: "puff", body: "pear"),
        .init(name: "Deer", color: 0xca926d, ears: "antler", face: "spots", tail: "puff", body: "tall"),
        .init(name: "Elephant", color: 0xa39fcf, ears: "fan", face: "trunk", tail: "cord", body: "wide"),
        .init(name: "Crocodile", color: 0x91c38c, ears: "low", face: "snout", tail: "spike", body: "cat"),
        .init(name: "Frog", color: 0xa9d378, ears: "eyes", face: "smile", tail: "none", body: "wide"),
        .init(name: "Hedgehog", color: 0xcd906d, ears: "spines", face: "nose", tail: "none", body: "pear"),
        .init(name: "Squirrel", color: 0xd89056, ears: "point", face: "spots", tail: "curl", body: "pear"),
        .init(name: "Turtle", color: 0x83c49f, ears: "low", face: "smile", tail: "cord", body: "shell"),
        .init(name: "Penguin", color: 0x9396c9, ears: "low", face: "beak", tail: "feather", body: "bird"),
        .init(name: "Crane", color: 0xf0d2b6, ears: "tuft", face: "spear", tail: "feather", body: "tall"),
        .init(name: "Koala", color: 0xaebaca, ears: "fan", face: "oval", tail: "none", body: "pear"),
        .init(name: "Monkey", color: 0xd4a374, ears: "round", face: "mask", tail: "cord", body: "tall"),
        .init(name: "Mouse", color: 0xddabc2, ears: "round", face: "nose", tail: "cord", body: "cat"),
        .init(name: "Bat", color: 0xad91ce, ears: "point", face: "oval", tail: "none", body: "wing"),
        .init(name: "Goat", color: 0xdec49d, ears: "horn", face: "beard", tail: "brush", body: "tall"),
        .init(name: "Otter", color: 0xbb8561, ears: "low", face: "mask", tail: "brush", body: "cat"),
        .init(name: "Gecko", color: 0x97c98d, ears: "eyes", face: "spots", tail: "spike", body: "tall"),
        .init(name: "Moth", color: 0xe5accc, ears: "antler", face: "discs", tail: "none", body: "wing"),
        .init(name: "Seal", color: 0x93bdce, ears: "low", face: "oval", tail: "feather", body: "wide"),
        .init(name: "Lion cub", color: 0xe9b061, ears: "mane", face: "nose", tail: "cord", body: "cat")
    ]
    static var puppetNames: [String] { cast.map(\.name) }
    static func hasTail(_ index: Int) -> Bool { cast[index].tail != "none" }

    private static let palettes: [(UInt32, UInt32, UInt32)] = [
        (0xd35d47, 0xf4b564, 0x6a3449), (0x353663, 0xb18cc5, 0x403557),
        (0x823c55, 0xf1a66e, 0x613451), (0x427977, 0xa9cf9f, 0x3e5a62),
        (0x8280ac, 0xe8c2c8, 0x63577d), (0x4c879a, 0xf4cf9f, 0x516886),
        (0x453456, 0xb97186, 0x422f50), (0x3c4774, 0xa5ad87, 0x414067),
        (0x55819e, 0xd9e6d9, 0x485d7d), (0x815365, 0xeec793, 0x65415d),
        (0xb85f57, 0xf2bc82, 0x744055), (0x535b79, 0xa0adbb, 0x46465e)
    ]

    @MainActor private static let sceneryCache = NSCache<NSString, UIImage>()

    static func lamp(_ light: StageLight) -> UIColor {
        switch light {
        case .amber: ink(0xf6b05d)
        case .rose: ink(0xef8f8b)
        case .moon: ink(0x9baff5)
        }
    }

    static func actorPosition(_ pose: Pose, framing: Framing) -> CGPoint {
        let x = pose.x * size.width
        let y = pose.y * size.height
        guard framing == .close else { return CGPoint(x: x, y: y) }
        return CGPoint(x: 480 + (x - 480) * 1.27, y: 272 + (y - 300) * 1.27)
    }

    @MainActor static func frame(play: Play, time: Double) -> UIImage {
        let point = play.scene(at: time)
        return frame(scene: play.scenes[point.index], progress: point.progress, shadow: play.challenge)
    }

    @MainActor static func frame(scene: Scene, progress: Double, shadow: Bool) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let context = renderer.cgContext
            scenery(scene.set, light: scene.light ?? .amber, format: format).draw(at: .zero)
            let actors = scene.actors.map { actor in
                let pose = actor.start.moving(to: actor.end, fraction: progress)
                return (cast[actor.puppet], actorPosition(pose, framing: scene.framing), pose)
            }
            let scale: CGFloat = scene.framing == .close ? 1.92 : 1.57
            for (_, location, _) in actors {
                let grip = CGPoint(x: location.x - 15, y: location.y + 22)
                line([(grip.x, grip.y), (grip.x + 90, 553)], 10, dark, context)
                line([(grip.x + 3, grip.y + 14), (grip.x + 91, 549)], 2, ink(0x754836), context)
            }
            for (item, location, pose) in actors {
                context.saveGState()
                context.translateBy(x: location.x, y: location.y)
                context.scaleBy(x: scale, y: scale)
                puppet(item, pose, shadow, context)
                context.restoreGState()
            }
            caption(scene.title)
        }
    }

    @MainActor private static func scenery(_ index: Int, light: StageLight,
                                           format: UIGraphicsImageRendererFormat) -> UIImage {
        let key = "\(index):\(light.rawValue)" as NSString
        if let image = sceneryCache.object(forKey: key) { return image }
        let image = UIGraphicsImageRenderer(size: size, format: format).image {
            backdrop(index, light: light, $0.cgContext)
        }
        sceneryCache.countLimit = 15
        sceneryCache.setObject(image, forKey: key)
        return image
    }

    @MainActor static func thumbnail(puppet index: Int) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 125, height: 125), format: format).image { renderer in
            let context = renderer.cgContext
            context.translateBy(x: 67, y: 72)
            context.scaleBy(x: 0.67, y: 0.67)
            puppet(cast[index], Pose(x: 0), false, context)
        }
    }

    private static func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UIColor, _ c: CGContext) {
        c.setFillColor(color.cgColor)
        c.fillEllipse(in: CGRect(x: x, y: y, width: w, height: h))
    }

    private static func polygon(_ points: [(CGFloat, CGFloat)], _ color: UIColor, _ c: CGContext) {
        guard let first = points.first else { return }
        c.beginPath()
        c.move(to: CGPoint(x: first.0, y: first.1))
        for (x, y) in points.dropFirst() { c.addLine(to: CGPoint(x: x, y: y)) }
        c.closePath()
        c.setFillColor(color.cgColor)
        c.fillPath()
    }

    private static func line(_ points: [(CGFloat, CGFloat)], _ width: CGFloat, _ color: UIColor, _ c: CGContext) {
        c.setLineCap(.round)
        c.setLineJoin(.round)
        c.setLineWidth(width)
        c.setStrokeColor(color.cgColor)
        c.beginPath()
        for (index, point) in points.enumerated() {
            let location = CGPoint(x: point.0, y: point.1)
            if index == 0 { c.move(to: location) } else { c.addLine(to: location) }
        }
        c.strokePath()
    }

    private static func backdrop(_ index: Int, light: StageLight, _ c: CGContext) {
        let (edgeColor, _, ground) = palettes[index]
        let core: UIColor
        let rim: UIColor
        switch light {
        case .amber:
            core = ink(0xffdf96)
            rim = ink(0x884331)
        case .rose:
            core = ink(0xffc7a6)
            rim = ink(0x703642)
        case .moon:
            core = ink(0xccc6f1)
            rim = ink(0x333358)
        }
        let layer = ink(ground).withAlphaComponent(0.55)
        let fine = lamp(light).withAlphaComponent(0.66)
        let base = dark.withAlphaComponent(0.77)
        c.setFillColor(ink(edgeColor).cgColor)
        c.fill(CGRect(origin: .zero, size: size))
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: [core.cgColor, lamp(light).cgColor, rim.cgColor] as CFArray,
                                     locations: [0, 0.53, 1]) {
            c.drawRadialGradient(gradient, startCenter: CGPoint(x: 490, y: 205), startRadius: 12,
                                 endCenter: CGPoint(x: 480, y: 245), endRadius: 560, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        // Fine threads and flecks give the backlit screen a woven surface.
        for y in stride(from: 2, to: 540, by: 4) {
            line([(0, CGFloat(y)), (960, CGFloat(y))], 0.55, dark.withAlphaComponent(0.14), c)
        }
        for i in 0..<830 {
            let x = CGFloat((i * 197 + i * i * 19) % 960)
            let y = CGFloat((i * 137 + i * i * 7) % 540)
            oval(x, y, i.isMultiple(of: 8) ? 2 : 1, 1, UIColor.white.withAlphaComponent(0.16), c)
        }
        switch index {
        case 0:
            oval(560, 66, 122, 122, fine, c)
            for x: CGFloat in [44, 131, 218, 795, 884, 944] {
                line([(x, 414), (x + 12, 208), (x - 3, 5)], 19, layer, c)
                line([(x + 10, 170), (x + 72, 81), (x + 98, 68)], 8, layer, c)
                oval(x - 62, 18 + x.truncatingRemainder(dividingBy: 74), 157, 69, layer, c)
            }
        case 1:
            oval(638, 67, 110, 110, fine, c)
            line([(40, 390), (247, 313), (465, 284), (683, 309), (922, 390)], 13, layer, c)
            for x in stride(from: 71, through: 900, by: 47) {
                let y = CGFloat(283 + abs(x - 475) * abs(x - 475) / 1770)
                line([(CGFloat(x), y), (CGFloat(x), y + 76)], 6, layer, c)
            }
        case 2, 11:
            line([(0, 68), (240, 129), (480, 151), (720, 128), (960, 64)], 3, layer, c)
            for i in 0..<10 {
                let x = CGFloat(i * 103 - 12)
                let h = CGFloat(212 + i * 411 % 145)
                polygon([(x, 445), (x, h), (x + 49, h - 48), (x + 94, h), (x + 94, 445)], layer, c)
                for y in stride(from: Int(h) + 32, to: 419, by: 44) {
                    c.setFillColor(fine.cgColor)
                    c.fill(CGRect(x: x + 37, y: CGFloat(y), width: 14, height: 22))
                }
                if index == 2 { oval(x + 54, 140 - abs(x - 450) / 7, 17, 26, fine, c) }
                if index == 11 {
                    for j in 0..<7 {
                        let dropX = x + CGFloat(j * 13)
                        let y = CGFloat((j * 83 + i * 57) % 380)
                        line([(dropX, y), (dropX - 10, y + 29)], 1.5, fine, c)
                    }
                }
            }
        case 3, 5:
            oval(686, 91, 87, 87, fine, c)
            for row in 0..<9 {
                let y = CGFloat(274 + row * 18)
                for column in 0..<9 {
                    let x = CGFloat(column * 125 - row * 21 % 112)
                    line([(x, y), (x + 32, y - 2), (x + 78, y)], 2, fine, c)
                }
            }
            for x: CGFloat in [28, 57, 106, 151, 815, 869, 904, 948] {
                if index == 3 {
                    line([(x, 459), (x + 9, 350), (x - 7, 260 + x.truncatingRemainder(dividingBy: 73))], 4, base, c)
                    oval(x - 17, 250 + x.truncatingRemainder(dividingBy: 73), 18, 30, base, c)
                } else {
                    polygon([(x - 41, 444), (x - 19, 411), (x + 36, 383 + x.truncatingRemainder(dividingBy: 37)),
                             (x + 62, 444)], layer, c)
                }
            }
        case 4:
            for i in 0..<8 {
                let x = CGFloat(i * 136 - 50)
                let y = CGFloat(321 - i * 32)
                oval(x, y, 147, 56, fine, c)
                oval(x + 25, y - 20, 74, 62, fine, c)
            }
        case 6:
            for i in 0..<13 {
                let x = CGFloat(i * 82 - 35)
                let h = CGFloat(49 + (i * 103) % 171)
                polygon([(x, -10), (x + 110, -10), (x + 43, h)], layer, c)
                polygon([(x, 465), (x + 36, 447 - h * 0.5), (x + 104, 463)], base, c)
            }
        case 7:
            for i in 0..<23 {
                let x = CGFloat((i * 173) % 927)
                let y = CGFloat(64 + (i * 117) % 313)
                oval(x - 8, y - 8, 21, 21, fine.withAlphaComponent(0.18), c)
                oval(x, y, 5, 5, fine, c)
            }
            for x: CGFloat in [34, 79, 132, 816, 868, 920] {
                let y = 316 + x.truncatingRemainder(dividingBy: 70)
                line([(x + 13, 455), (x + 4, y)], 5, base, c)
                oval(x - 16, y, 41, 18, layer, c)
            }
        case 8, 10:
            for i in 0..<5 {
                let x = CGFloat(i * 221)
                let y = CGFloat(167 + (i * 97) % 145)
                if index == 8 {
                    polygon([(x - 170, 449), (x, y), (x + 235, 449)], layer, c)
                    polygon([(x - 39, y + 65), (x, y), (x + 61, y + 73), (x + 10, y + 52)], fine, c)
                } else {
                    let arch = UIBezierPath(ovalIn: CGRect(x: x - 56, y: y, width: 186, height: 295))
                    arch.lineWidth = 17
                    layer.setStroke()
                    arch.stroke()
                }
            }
        default:
            for i in 0..<4 {
                let y = CGFloat(114 + i * 92)
                line([(35, y + 54), (925, y + 54)], 8, layer, c)
                for j in 0..<27 where !(10...15).contains(j) {
                    let x = CGFloat(43 + j * 32)
                    let h = CGFloat(24 + (j * 913 + i * 111) % 39)
                    polygon([(x, y + 52), (x + 2, y + 52 - h), (x + 22, y + 52 - h),
                             (x + 22, y + 52)], j % 3 == 0 ? fine : layer, c)
                }
            }
        }
        let groundLine = UIBezierPath()
        groundLine.move(to: CGPoint(x: 0, y: 445))
        groundLine.addCurve(to: CGPoint(x: 960, y: 424), controlPoint1: CGPoint(x: 287, y: 371),
                            controlPoint2: CGPoint(x: 706, y: 485))
        groundLine.addLine(to: CGPoint(x: 960, y: 540))
        groundLine.addLine(to: CGPoint(x: 0, y: 540))
        groundLine.close()
        base.setFill()
        groundLine.fill()
        for i in 0..<57 {
            let x = CGFloat((i * 181) % 955)
            let y = CGFloat(457 + i * 19 % 62)
            line([(x, y), (x + CGFloat(6 + i % 23), y - 2)], 1, fine.withAlphaComponent(0.16), c)
        }
    }

    private static func puppet(_ item: Puppet, _ pose: Pose, _ shadow: Bool, _ c: CGContext) {
        let paper = shadow ? dark : ink(item.color).mixed(with: dark, amount: 0.77)
        let detail = shadow ? dark : ink(item.color).mixed(with: dark, amount: 0.56)
        let pin = shadow ? dark : ink(0xd99d56)
        func joint(_ x: CGFloat, _ y: CGFloat, _ angle: Double, draw: () -> Void) {
            c.saveGState()
            c.translateBy(x: x, y: y)
            c.rotate(by: angle * .pi / 180)
            draw()
            c.restoreGState()
        }
        joint(-20, 13, pose.tail) {
            switch item.tail {
            case "curl":
                line([(0, 0), (-32, 13), (-55, -4), (-58, -35), (-42, -45), (-27, -37), (-28, -24)], 16, dark, c)
                if !shadow { line([(-55, -21), (-54, -37), (-43, -42)], 4, paper, c) }
            case "brush":
                polygon([(3, 8), (-37, 15), (-76, -6), (-89, -43), (-47, -38), (-25, -6)], dark, c)
                polygon([(-89, -43), (-63, -41), (-66, -22)], detail, c)
            case "puff": oval(-40, -8, 26, 24, dark, c)
            case "cord": line([(0, 0), (-39, 13), (-67, -2), (-75, -24)], 8, dark, c)
            case "spike": polygon([(2, 8), (-52, 18), (-86, -21), (-56, -10), (-26, -12)], dark, c)
            case "feather": polygon([(8, 0), (-50, 25), (-61, 8), (-50, -9)], dark, c)
            default: break
            }
        }
        let wide: CGFloat = ["wide", "shell"].contains(item.body) ? 37 : 27
        let tall: CGFloat = item.body == "tall" ? 70 : 56
        for sign: CGFloat in [-1, 1] {
            line([(sign * 14, 16), (sign * 19, 46), (sign * 24 + 6, 48)], item.body == "tall" ? 10 : 16, dark, c)
        }
        oval(-wide - 3, -33, (wide + 3) * 2, tall + 7, dark, c)
        oval(-wide, -30, wide * 2, tall, paper, c)
        if item.body == "shell" {
            oval(-29, -23, 58, 42, detail, c)
            for x: CGFloat in [-12, 1, 14] { line([(x, -20), (x - 7, -3), (x, 15)], 3, paper, c) }
        } else {
            oval(-12, -16, 24, 31, detail, c)
        }
        for side: CGFloat in [-1, 1] {
            joint(side * (wide - 6), -15, side < 0 ? pose.left : pose.right) {
                let spread: CGFloat = ["bird", "wing"].contains(item.body) ? 27 : 13
                polygon([(0, -9), (side * (spread + 11), 18), (side * spread, 30), (0, 18),
                         (-side * 8, 4)], dark, c)
                line([(0, 2), (side * spread, 23)], 5, paper, c)
                oval(-4, -4, 8, 8, pin, c)
            }
        }
        joint(0, -35, pose.head) {
            for side: CGFloat in [-1, 1] {
                let x = side * 19
                switch item.ears {
                case "round": oval(x - 12, -48, 24, 25, dark, c); oval(x - 8, -44, 16, 16, paper, c)
                case "long": oval(x - 9, -74, 18, 52, dark, c); oval(x - 5, -69, 10, 34, paper, c)
                case "point", "tuft": polygon([(x - side * 10, -27), (x + side * 8, -58), (x + side * 16, -24)], dark, c)
                case "antler":
                    line([(x, -31), (x + side * 8, -63), (x + side * 20, -71)], 5, dark, c)
                    line([(x + side * 7, -58), (x - side * 2, -69)], 4, dark, c)
                case "fan": oval(x - 20, -45, 37, 35, dark, c); oval(x - 16, -41, 27, 24, paper, c)
                case "eyes": oval(x - 12, -44, 24, 27, dark, c); oval(x - 8, -40, 16, 16, detail, c)
                case "horn": polygon([(x - 10, -28), (x + side * 6, -63), (x + side * 9, -41), (x + 11, -25)], dark, c)
                case "spines", "mane":
                    for tooth in 0..<5 {
                        let y = CGFloat(-45 + tooth * 10)
                        polygon([(x, y + 13), (x + side * 25, y + 4), (x, y - 8)], dark, c)
                    }
                default: break
                }
            }
            oval(-33, -37, 66, 53, dark, c)
            oval(-29, -33, 58, 44, paper, c)
            switch item.face {
            case "stripes":
                for side: CGFloat in [-1, 1] {
                    polygon([(side * 28, -26), (side * 11, -18), (side * 29, -17)], dark, c)
                    polygon([(side * 28, -6), (side * 14, 0), (side * 27, 4)], dark, c)
                }
                polygon([(-7, -33), (0, -18), (7, -33)], dark, c)
            case "discs", "patches":
                let color = item.face == "discs" ? detail : dark
                oval(-26, -28, 24, 25, color, c); oval(2, -28, 24, 25, color, c)
            case "mask": oval(-24, -23, 48, 27, detail, c)
            case "trunk": line([(6, -3), (21, 8), (27, 25), (37, 22)], 17, dark, c)
            case "snout": oval(0, -9, 51, 24, dark, c); line([(10, 5), (44, 5)], 2, detail, c)
            case "beak", "spear":
                let length: CGFloat = item.face == "beak" ? 21 : 47
                polygon([(10, -9), (29 + length, -2), (10, 7)], dark, c)
                polygon([(13, -7), (25 + length, -2), (13, 4)], detail, c)
            case "spots":
                for x: CGFloat in [-23, 20] {
                    oval(x, -6, 4, 4, detail, c); oval(x - 2, 0, 3, 3, detail, c)
                }
            case "beard": polygon([(-8, 7), (3, 27), (14, 7)], dark, c)
            case "smile": line([(-11, -3), (0, 3), (11, -3)], 3, dark, c)
            default: oval(-7, -7, 15, 8, dark, c)
            }
            let eyes = ink(0xf6c482)
            if !shadow {
                oval(-16, -19, 5, 7, eyes, c)
                oval(11, -19, 5, 7, eyes, c)
            }
            oval(-4, 10, 8, 8, pin, c)
        }
    }

    private static func caption(_ title: String) {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byTruncatingTail
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont(name: "Georgia-Bold", size: 33) ?? UIFont.systemFont(ofSize: 35, weight: .semibold),
            .foregroundColor: ink(0xffefcb), .paragraphStyle: paragraph
        ]
        let text = NSAttributedString(string: title, attributes: attributes)
        let bounds = text.boundingRect(with: CGSize(width: 790, height: 91),
                                       options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        let height = min(91, ceil(bounds.height))
        let width = min(790, ceil(bounds.width))
        dark.withAlphaComponent(0.90).setFill()
        UIBezierPath(roundedRect: CGRect(x: (960 - width) / 2 - 22, y: 506 - height - 12,
                                        width: width + 44, height: height + 24), cornerRadius: 14).fill()
        text.draw(with: CGRect(x: 85, y: 506 - height, width: 790, height: height + 1),
                  options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
    }
}

private extension UIColor {
    func mixed(with color: UIColor, amount: CGFloat) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        var otherR: CGFloat = 0, otherG: CGFloat = 0, otherB: CGFloat = 0, otherA: CGFloat = 1
        getRed(&r, green: &g, blue: &b, alpha: &a)
        color.getRed(&otherR, green: &otherG, blue: &otherB, alpha: &otherA)
        let keep = 1 - amount
        return UIColor(red: r * keep + otherR * amount, green: g * keep + otherG * amount,
                       blue: b * keep + otherB * amount, alpha: a * keep + otherA * amount)
    }
}
