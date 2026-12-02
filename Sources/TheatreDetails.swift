import SwiftUI

enum TheatreInk {
    static let night = Color(red: 0.075, green: 0.046, blue: 0.081)
    static let plum = Color(red: 0.16, green: 0.085, blue: 0.14)
    static let wine = Color(red: 0.31, green: 0.105, blue: 0.14)
    static let cloth = Color(red: 0.48, green: 0.17, blue: 0.21)
    static let brass = Color(red: 0.96, green: 0.72, blue: 0.43)
    static let paper = Color(red: 0.99, green: 0.91, blue: 0.79)
    static let dust = Color(red: 0.73, green: 0.62, blue: 0.63)
    static let rule = brass.opacity(0.26)
}

struct CurtainWing: View {
    var mirrored = false

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            var fabric = Path()
            fabric.move(to: .zero)
            fabric.addLine(to: CGPoint(x: w, y: 0))
            fabric.addQuadCurve(to: CGPoint(x: w * 0.43, y: h * 0.55),
                                control: CGPoint(x: w * 0.8, y: h * 0.42))
            fabric.addQuadCurve(to: CGPoint(x: w * 0.74, y: h),
                                control: CGPoint(x: w * 0.31, y: h * 0.76))
            fabric.addLine(to: CGPoint(x: 0, y: h))
            fabric.closeSubpath()
            context.fill(fabric, with: .linearGradient(
                Gradient(colors: [TheatreInk.night, TheatreInk.cloth, TheatreInk.wine]),
                startPoint: .zero, endPoint: CGPoint(x: w, y: 0)
            ))
            for fold in 0..<4 {
                let x = w * (0.18 + Double(fold) * 0.19)
                var pleat = Path()
                pleat.move(to: CGPoint(x: x, y: 0))
                pleat.addQuadCurve(to: CGPoint(x: x * 0.49, y: h * 0.55),
                                   control: CGPoint(x: x * 0.92, y: h * 0.39))
                pleat.addQuadCurve(to: CGPoint(x: x * 0.84, y: h),
                                   control: CGPoint(x: x * 0.43, y: h * 0.74))
                context.stroke(pleat, with: .color(TheatreInk.night.opacity(0.45)), lineWidth: 1.4)
            }
            var tie = Path()
            tie.move(to: CGPoint(x: 0, y: h * 0.57))
            tie.addQuadCurve(to: CGPoint(x: w * 0.48, y: h * 0.54),
                             control: CGPoint(x: w * 0.27, y: h * 0.62))
            context.stroke(tie, with: .color(TheatreInk.brass), lineWidth: 1.1)
            var tassel = Path()
            tassel.move(to: CGPoint(x: w * 0.43, y: h * 0.56))
            tassel.addLine(to: CGPoint(x: w * 0.54, y: h * 0.68))
            tassel.addLine(to: CGPoint(x: w * 0.65, y: h * 0.7))
            context.stroke(tassel, with: .color(TheatreInk.brass), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
        .scaleEffect(x: mirrored ? -1 : 1, y: 1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct Perforations: View {
    var body: some View {
        Canvas { context, size in
            for index in 0..<Int(size.width / 12) {
                let x = Double(index) * 12 + 4
                let hole = CGRect(x: x, y: 1, width: 5, height: 3)
                context.fill(Path(roundedRect: hole, cornerRadius: 0.8), with: .color(TheatreInk.brass.opacity(0.36)))
            }
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }
}

struct TicketEdge: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: 0, y: 0))
        p.addLine(to: CGPoint(x: w, y: 0))
        p.addLine(to: CGPoint(x: w, y: h / 2 - 5))
        p.addQuadCurve(to: CGPoint(x: w, y: h / 2 + 5), control: CGPoint(x: w - 9, y: h / 2))
        p.addLine(to: CGPoint(x: w, y: h))
        p.addLine(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: 0, y: h / 2 + 5))
        p.addQuadCurve(to: CGPoint(x: 0, y: h / 2 - 5), control: CGPoint(x: 9, y: h / 2))
        p.closeSubpath()
        return p
    }
}

struct FilmFrame: View, Equatable {
    let shot: Scene
    let name: String
    let duration: String
    let active: Bool
    let shadow: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(uiImage: StageArt.frame(scene: shot, progress: 0.32, shadow: shadow))
                .resizable().frame(width: 96, height: 54).accessibilityHidden(true)
            HStack(spacing: 3) {
                Text(name).lineLimit(1).minimumScaleFactor(0.72)
                Spacer(minLength: 0)
                Text(duration).monospacedDigit()
            }
            .font(.caption2.weight(.semibold))
            .frame(width: 96)
        }
        .padding(4)
        .foregroundStyle(active ? TheatreInk.brass : TheatreInk.paper)
        .background(active ? TheatreInk.wine : TheatreInk.plum)
        .overlay { Rectangle().strokeBorder(active ? TheatreInk.brass : TheatreInk.rule) }
    }
}
