import SwiftUI

struct TheatreHome: View {
    @AppStorage("hasOpenedTheatre") private var opened = false

    #if DEBUG && targetEnvironment(simulator)
    @State private var enteredScreenshotTheatre = false
    #endif

    var body: some View {
        #if DEBUG && targetEnvironment(simulator)
        if let screen = AppStoreShots.screen {
            Group {
                if screen == .paperTigerIntroduction && !enteredScreenshotTheatre {
                    TheatreIntroduction { enteredScreenshotTheatre = true }
                } else {
                    Studio()
                }
            }
            .environment(\.locale, Locale(identifier: StudioLocale.base))
            .environment(\.layoutDirection, .leftToRight)
            .transaction {
                $0.animation = nil
                $0.disablesAnimations = true
            }
        } else {
            normalLaunch
        }
        #else
        normalLaunch
        #endif
    }

    @ViewBuilder private var normalLaunch: some View {
        if opened { Studio() }
        else { TheatreIntroduction { opened = true } }
    }
}

private struct TheatreIntroduction: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.layoutDirection) private var direction
    @State private var page = 0
    @State private var position = 0.0
    @State private var opening = false
    var enter: () -> Void

    private var reduceMotion: Bool {
        #if DEBUG && targetEnvironment(simulator)
        if AppStoreShots.screen == .paperTigerIntroduction { return true }
        #endif
        return systemReduceMotion
    }

    private let titles = ["A tiger made of paper", "A shadow grows", "The curtain opens"]
    private let instructions = [
        "Bend the joints and give your paper tiger a pose.",
        "Change the light and watch the shadow fill the screen.",
        "Move the cub onstage and make the first scene yours."
    ]

    var body: some View {
        GeometryReader { area in
            let compact = area.size.height < 500
            VStack(alignment: .leading, spacing: compact ? 8 : 13) {
                HStack {
                    Text(verbatim: appDisplayName)
                        .accessibilityIdentifier("brandTitle")
                        .font(.system(.title2, design: .serif).weight(.semibold))
                    Spacer()
                    Button(tr("Skip"), action: enter)
                        .font(.callout.weight(.semibold))
                        .padding(.horizontal, 12).frame(height: 44)
                        .accessibilityIdentifier("introSkip")
                }
                Group {
                    if compact {
                        HStack(spacing: 28) { illustration; captions }
                    } else {
                        VStack(alignment: .leading, spacing: 18) { illustration; captions }
                    }
                }
                .frame(maxHeight: .infinity)
                navigation
            }
            .padding(.horizontal, compact ? 38 : 24)
            .padding(.vertical, 8)
            .frame(maxWidth: 1050)
            .frame(maxWidth: .infinity)
        }
        .background(TheatreInk.night.ignoresSafeArea())
        .foregroundStyle(TheatreInk.paper)
        .disabled(opening)
        .accessibilityAction(named: Text(tr("Next"))) { advance() }
        .accessibilityAction(named: Text(tr("Back"))) { go(to: page - 1) }
    }

    private var illustration: some View {
        GeometryReader { area in
            IntroArtwork(position: reduceMotion ? Double(page) : position)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(TheatreInk.rule) }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 8)
                    .onChanged { value in
                        guard !reduceMotion else { return }
                        position = min(3, max(0, Double(page) + travel(value.translation.width, width: area.size.width)))
                    }
                    .onEnded { value in
                        let distance = travel(value.translation.width, width: area.size.width)
                        if distance > 0.20 { advance() }
                        else if distance < -0.20 { go(to: page - 1) }
                        else { go(to: page) }
                    })
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(tr(titles[page]))
                .accessibilityIdentifier("introArtwork")
        }
    }

    private var captions: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(tr(titles[page]))
                .font(.system(.largeTitle, design: .serif).weight(.medium))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("introTitle")
            Text(tr(instructions[page]))
                .font(.body).foregroundStyle(TheatreInk.paper.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: 570, alignment: .leading)
    }

    private var navigation: some View {
        HStack(spacing: 10) {
            Button(tr("Back")) { go(to: page - 1) }
                .frame(minHeight: 44)
                .foregroundStyle(TheatreInk.paper)
                .disabled(page == 0)
                .opacity(page == 0 ? 0 : 1)
                .accessibilityHidden(page == 0)
                .accessibilityIdentifier("introBack")
            HStack(spacing: 0) {
                ForEach(titles.indices, id: \.self) { index in
                    Button { go(to: index) } label: {
                        Capsule().fill(index == page ? TheatreInk.brass : TheatreInk.dust.opacity(0.47))
                            .frame(width: index == page ? 14 : 6, height: 6)
                            .frame(width: 31, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tr(titles[index]))
                    .accessibilityAddTraits(index == page ? .isSelected : [])
                }
            }
            Spacer(minLength: 0)
            Button(action: advance) {
                Text(tr(page == 2 ? "Enter the stage" : "Next"))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 13).frame(minHeight: 44)
                    .foregroundStyle(TheatreInk.night)
                    .background(TheatreInk.brass, in: RoundedRectangle(cornerRadius: 4))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("introNext")
        }
        .font(.callout.weight(.semibold))
        .frame(maxWidth: 590)
        .frame(maxWidth: .infinity)
    }

    private func travel(_ dx: Double, width: Double) -> Double {
        (direction == .rightToLeft ? dx : -dx) / max(1, width * 0.66)
    }

    private func go(to index: Int) {
        let target = min(titles.count - 1, max(0, index))
        page = target
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.31)) { position = Double(target) }
    }

    private func advance() {
        guard page == 2 else { go(to: page + 1); return }
        guard !reduceMotion else { enter(); return }
        opening = true
        withAnimation(.easeOut(duration: 0.33)) { position = 3 }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(335))
            enter()
        }
    }
}

private struct IntroArtwork: View, Animatable {
    var position: Double
    var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    private func bound(_ n: Double) -> Double { min(1, max(0, n)) }
    private func lerp(_ first: Double, _ second: Double, _ t: Double) -> Double {
        first + (second - first) * t
    }

    var body: some View {
        Canvas { context, size in
            let tiger = bound(position)
            let curtain = bound(position - 1)
            let exit = bound(position - 2)
            let w = size.width, h = size.height
            let side = min(w, h)
            let midpoint = CGPoint(x: w * 0.5, y: h * 0.47)
            let paperTop = tone(0x9b3733, 0x393363, 0x562336, tiger, curtain, opening: 0x4c2633, exit: exit)
            let paperBottom = tone(0xe59a57, 0x765980, 0xc36643, tiger, curtain, opening: 0xf0ac66, exit: exit)
            let lamp = tone(0xffdf8e, 0xc9bbfa, 0xffdf96, tiger, curtain)
            let dark = tone(0x642839, 0x241322, 0x2a1325, tiger, curtain)
            let cut = tone(0xf19c55, 0x272043, 0x672b3f, tiger, curtain)
            let ink = tone(0x612333, 0x292443, 0x351b2a, tiger, curtain)

            context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: [paperTop, paperBottom]), startPoint: .zero, endPoint: CGPoint(x: w, y: h)
            ))
            let halo = CGRect(x: midpoint.x - side * (0.36 + tiger * 0.06),
                              y: midpoint.y - side * (0.34 + tiger * 0.05),
                              width: side * (0.72 + tiger * 0.12), height: side * (0.68 + tiger * 0.10))
            context.fill(Path(ellipseIn: halo), with: .radialGradient(
                Gradient(colors: [lamp, lamp.opacity(0.65), lamp.opacity(0.02)]),
                center: midpoint, startRadius: 5, endRadius: halo.width / 2
            ))
            var frame = Path()
            frame.addRoundedRect(in: CGRect(x: 12, y: 12, width: w - 24, height: h - 24),
                                 cornerSize: CGSize(width: 4, height: 4))
            context.stroke(frame, with: .color(TheatreInk.paper.opacity(0.38)), lineWidth: 1)
            for i in 0..<38 {
                let x = w * Double((i * 73 + 9) % 101) / 101
                let y = h * Double((i * 39 + 14) % 101) / 101
                let shift = (Double(i % 5) - 2) * position * 4
                let d = i.isMultiple(of: 7) ? 2.8 : 1.2
                context.fill(Path(ellipseIn: CGRect(x: x + shift, y: y, width: d, height: d)),
                             with: .color(lamp.opacity(i.isMultiple(of: 7) ? 0.8 : 0.34)))
            }

            var layers = context
            layers.translateBy(x: midpoint.x + side * (0.075 * tiger - 0.075 * curtain),
                               y: midpoint.y + side * (0.09 * tiger - 0.12 * curtain))
            layers.scaleBy(x: side, y: side)

            var puppet = layers
            puppet.addFilter(.alphaThreshold(min: 0.01, color: dark.opacity(0.35)))
            puppet.translateBy(x: 0.023 + tiger * 0.055, y: 0.027 + tiger * 0.025)
            puppet.scaleBy(x: 1 + tiger * 0.08, y: 1 + tiger * 0.08)
            puppet.fill(outline(tiger: tiger, curtain: curtain), with: .color(dark))
            let puppetOpacity = 1 - curtain
            let earRadius = 0.063 + tiger * 0.029
            for sign: Double in [-1, 1] {
                let x = sign * (0.193 + tiger * 0.084)
                let y = -0.212 - tiger * 0.049
                let ear = CGRect(x: x - earRadius, y: y - earRadius, width: earRadius * 2, height: earRadius * 2)
                layers.fill(Path(ellipseIn: ear), with: .color(ink.opacity(puppetOpacity)))
                layers.fill(Path(ellipseIn: ear.insetBy(dx: 0.014, dy: 0.014)),
                            with: .color(cut.opacity(puppetOpacity)))
            }
            let bib = CGRect(x: -0.14 - tiger * 0.039, y: 0.126, width: 0.28 + tiger * 0.078, height: 0.252)
            layers.fill(Path(ellipseIn: bib), with: .color(ink.opacity(puppetOpacity)))
            layers.fill(Path(ellipseIn: bib.insetBy(dx: 0.044, dy: 0.030)),
                        with: .color(cut.opacity(puppetOpacity * 0.9)))
            layers.fill(outline(tiger: tiger, curtain: curtain), with: .color(cut.opacity(1 - exit)))
            layers.stroke(outline(tiger: tiger, curtain: curtain), with: .color(lamp.opacity(0.62 * (1 - exit))),
                          lineWidth: 0.0035)

            var joints = layers
            joints.opacity = 1 - curtain
            drawPuppet(joints, tiger: tiger, ink: ink, lamp: lamp)

            var wings = context
            wings.opacity = curtain
            drawWing(wings, w: w, h: h, gap: exit, mirrored: false)
            drawWing(wings, w: w, h: h, gap: exit, mirrored: true)

            if curtain > 0 {
                var stage = context
                stage.opacity = curtain * (0.73 + 0.27 * exit)
                let stageWidth = w * 0.59
                let stageHeight = min(h * 0.30, stageWidth * 0.55)
                let box = CGRect(x: (w - stageWidth) / 2, y: h * (0.53 - exit * 0.17),
                                 width: stageWidth, height: stageHeight)
                stage.fill(Path(box), with: .linearGradient(Gradient(colors: [lamp, paperBottom]),
                           startPoint: CGPoint(x: box.midX, y: box.minY), endPoint: CGPoint(x: box.midX, y: box.maxY)))
                stage.stroke(Path(box), with: .color(dark), lineWidth: 5)
                let floor = CGRect(x: box.minX, y: box.maxY - stageHeight * 0.14, width: box.width, height: stageHeight * 0.14)
                stage.fill(Path(floor), with: .color(dark))
                let x = box.midX
                let y = box.midY
                let r = stageHeight * 0.14
                stage.fill(Path(ellipseIn: CGRect(x: x - r * 0.78, y: y - r, width: r * 1.56, height: r * 1.22)),
                           with: .color(dark))
                for sign: Double in [-1, 1] {
                    stage.fill(Path(ellipseIn: CGRect(x: x - r * 0.35 + sign * r * 0.56,
                                                       y: y - r * 1.32, width: r * 0.70, height: r * 0.72)),
                               with: .color(dark))
                }
                var rod = Path()
                rod.move(to: CGPoint(x: x + 2, y: y))
                rod.addLine(to: CGPoint(x: x + r * 0.75, y: floor.minY))
                stage.stroke(rod, with: .color(dark), lineWidth: 2)
            }
        }
    }

    private func outline(tiger: Double, curtain: Double) -> Path {
        let paper: [(Double, Double)] = [
            (-0.24, -0.07), (-0.25, -0.26), (-0.09, -0.24), (0, -0.20), (0.1, -0.24),
            (0.25, -0.26), (0.24, -0.07), (0.24, 0.09), (0.10, 0.17), (0, 0.20),
            (-0.10, 0.17), (-0.24, 0.09)
        ]
        let shadow: [(Double, Double)] = [
            (-0.34, -0.13), (-0.33, -0.31), (-0.13, -0.29), (0, -0.23), (0.15, -0.29),
            (0.33, -0.30), (0.34, -0.13), (0.34, 0.09), (0.17, 0.25), (0, 0.28),
            (-0.17, 0.25), (-0.34, 0.09)
        ]
        let canopy: [(Double, Double)] = [
            (-0.46, 0.02), (-0.46, -0.31), (-0.24, -0.31), (0, -0.31), (0.24, -0.31),
            (0.46, -0.31), (0.46, 0.02), (0.33, 0.16), (0.17, 0.11), (0, 0.18),
            (-0.17, 0.11), (-0.33, 0.16)
        ]
        let points = paper.indices.map { index in
            let a = paper[index], b = shadow[index], c = canopy[index]
            return CGPoint(x: lerp(lerp(a.0, b.0, tiger), c.0, curtain), y: lerp(lerp(a.1, b.1, tiger), c.1, curtain))
        }
        func middle(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
            CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }
        var shape = Path()
        shape.move(to: middle(points[points.count - 1], points[0]))
        for index in points.indices {
            shape.addQuadCurve(to: middle(points[index], points[(index + 1) % points.count]), control: points[index])
        }
        shape.closeSubpath()
        return shape
    }

    private func drawPuppet(_ ctx: GraphicsContext, tiger: Double, ink: Color, lamp: Color) {
        func line(_ points: [CGPoint], _ width: Double, _ colour: Color) {
            var path = Path()
            path.addLines(points)
            ctx.stroke(path, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
        for sign: Double in [-1, 1] {
            let shoulder = CGPoint(x: sign * (0.12 + 0.03 * tiger), y: 0.16 + 0.05 * tiger)
            let hand = CGPoint(x: sign * (0.20 + 0.18 * tiger), y: 0.32 - 0.14 * tiger)
            line([shoulder, hand], 0.045, ink)
            line([hand, CGPoint(x: hand.x + sign * 0.054, y: 0.47)], 0.007, ink)
            ctx.fill(Path(ellipseIn: CGRect(x: shoulder.x - 0.012, y: shoulder.y - 0.012, width: 0.024, height: 0.024)),
                     with: .color(lamp))
            let eyeX = sign * (0.095 + 0.055 * tiger)
            ctx.fill(Path(ellipseIn: CGRect(x: eyeX - 0.009, y: -0.053, width: 0.018, height: 0.029)),
                     with: .color(lamp))
            for stripe in 0..<2 {
                let y = -0.101 + Double(stripe) * 0.053
                line([CGPoint(x: sign * (0.22 + 0.10 * tiger), y: y),
                      CGPoint(x: sign * (0.16 + 0.06 * tiger), y: y + 0.019)], 0.013, ink.opacity(0.9))
            }
        }
        line([CGPoint(x: -0.026, y: 0.014), CGPoint(x: 0, y: 0.037), CGPoint(x: 0.026, y: 0.014)], 0.011, lamp)
        line([CGPoint(x: 0, y: -0.17), CGPoint(x: -0.014, y: -0.12), CGPoint(x: 0.011, y: -0.094)], 0.018, ink)
        line([CGPoint(x: -0.02, y: 0.19), CGPoint(x: 0.07, y: 0.49)], 0.011, ink)
    }

    private func drawWing(_ context: GraphicsContext, w: Double, h: Double, gap: Double, mirrored: Bool) {
        var ctx = context
        if mirrored { ctx.translateBy(x: w, y: 0); ctx.scaleBy(x: -1, y: 1) }
        let edge = w * (0.34 - 0.24 * gap)
        var cloth = Path()
        cloth.move(to: .zero)
        cloth.addLine(to: CGPoint(x: edge, y: 0))
        cloth.addQuadCurve(to: CGPoint(x: edge * 0.47, y: h * 0.58),
                           control: CGPoint(x: edge * 0.84, y: h * 0.42))
        cloth.addQuadCurve(to: CGPoint(x: edge * 0.72, y: h),
                           control: CGPoint(x: edge * 0.22, y: h * 0.73))
        cloth.addLine(to: CGPoint(x: 0, y: h))
        cloth.closeSubpath()
        ctx.fill(cloth, with: .linearGradient(Gradient(colors: [TheatreInk.night, TheatreInk.cloth, TheatreInk.wine]),
                 startPoint: .zero, endPoint: CGPoint(x: edge, y: 0)))
        for fold in 0..<5 {
            var path = Path()
            let x = Double(fold + 1) * edge / 6
            path.move(to: CGPoint(x: x, y: 0))
            path.addQuadCurve(to: CGPoint(x: x * 0.51, y: h * 0.58), control: CGPoint(x: x * 0.77, y: h * 0.37))
            path.addQuadCurve(to: CGPoint(x: x * 0.79, y: h), control: CGPoint(x: x * 0.35, y: h * 0.82))
            ctx.stroke(path, with: .color(TheatreInk.night.opacity(0.47)), lineWidth: 2)
        }
        var rope = Path()
        rope.move(to: CGPoint(x: 0, y: h * 0.60))
        rope.addQuadCurve(to: CGPoint(x: edge * 0.47, y: h * 0.57),
                          control: CGPoint(x: edge * 0.22, y: h * 0.64))
        ctx.stroke(rope, with: .color(TheatreInk.brass), lineWidth: 2)
    }

    private func tone(_ a: Int, _ b: Int, _ c: Int, _ t: Double, _ u: Double,
                      opening: Int? = nil, exit: Double = 0) -> Color {
        func channel(_ shift: Int) -> Double {
            let first = Double((a >> shift) & 255)
            let second = Double((b >> shift) & 255)
            let third = Double((c >> shift) & 255)
            let last = Double(((opening ?? c) >> shift) & 255)
            return lerp(lerp(lerp(first, second, t), third, u), last, exit) / 255
        }
        return Color(red: channel(16), green: channel(8), blue: channel(0))
    }
}
