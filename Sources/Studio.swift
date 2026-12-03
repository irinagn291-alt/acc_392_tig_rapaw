import AVFoundation
import SwiftUI

@main
struct TigRapawApp: App {
    var body: some SwiftUI.Scene {
        WindowGroup {
            WebLaunchView { _ in
                TheatreHome().preferredColorScheme(.dark)
            }
        }
    }
}

#if DEBUG && targetEnvironment(simulator)
enum AppStoreShots: String, CaseIterable {
    // Declaration order is the factory's zero-based App Store screen order.
    case stageEditor = "stage-editor"
    case storyLibrary = "story-library"
    case puppetPicker = "puppet-picker"
    case sceneryPicker = "scenery-picker"
    case creativeJournal = "creative-journal"
    case paperTigerIntroduction = "paper-tiger-introduction"

    static let screen: AppStoreShots? = {
        let process = ProcessInfo.processInfo
        let arguments = process.arguments

        func value(after flag: String) -> String? {
            guard let index = arguments.firstIndex(of: flag),
                  arguments.indices.contains(index + 1) else { return nil }
            return arguments[index + 1]
        }

        if arguments.contains("-ReviewScreen") {
            return value(after: "-ReviewScreen").flatMap(AppStoreShots.init(rawValue:))
        }
        guard arguments.contains("-AppStoreScreenshots") ||
                process.environment["APPSTORE_SCREENSHOTS"] == "1" else { return nil }
        let selection = value(after: "-AppStoreScreenshotScreen") ??
            process.environment["APPSTORE_SCREENSHOT_SCREEN"] ?? "0"
        guard let index = Int(selection), AppStoreShots.allCases.indices.contains(index) else { return nil }
        return AppStoreShots.allCases[index]
    }()
}
#endif

private let curtain = TheatreInk.night
private let panel = TheatreInk.plum
private let gold = TheatreInk.brass
private let cream = TheatreInk.paper

private enum StudioTab: String, CaseIterable {
    case stage = "Stage", stories = "Stories", journal = "Journal"
    var icon: String {
        switch self {
        case .stage: "theatermasks"
        case .stories: "book.closed"
        case .journal: "star"
        }
    }
}

private enum Choice: String, Identifiable {
    case cast, set
    var id: String { rawValue }
}

private enum Moment: String, CaseIterable {
    case start = "Start pose", end = "End pose"
    var fraction: Double { self == .start ? 0 : 1 }
}

struct Studio: View {
    @State private var archive: StudioArchive
    @State private var issue: String?
    @StateObject private var voice = Voice()
    @Environment(\.scenePhase) private var phase
    @State private var tab = StudioTab.stage
    @State private var selected = 0
    @State private var actor = 0
    @State private var placement: (index: Int, pose: Pose)?
    @State private var moment = Moment.start
    @State private var time = 0.0
    @State private var playing = false
    @State private var voiceScene: Int?
    @State private var picking: Choice?
    @State private var pendingStory: Int?
    @State private var replaceDraft = false
    @State private var pendingExercise: ShadowExercise?
    @State private var askingPermission = false
    @State private var progress: Double?
    @State private var exported: URL?
    private let stories: [Story]
    private var microphoneNotice: String {
        tr("Microphone access is off. You can still edit, preview and export your play.")
    }

    init() {
        let stories = Story.load()
        self.stories = stories
        #if DEBUG && targetEnvironment(simulator)
        if let screen = AppStoreShots.screen {
            let demo = Self.screenshotArchive(for: screen, featured: stories.first)
            let sceneIndex = screen == .sceneryPicker ? min(1, demo.play.scenes.count - 1) : 0
            _archive = State(initialValue: demo)
            _selected = State(initialValue: sceneIndex)
            _time = State(initialValue: Double(demo.play.elapsed(before: sceneIndex)))
            switch screen {
            case .storyLibrary: _tab = State(initialValue: .stories)
            case .puppetPicker: _picking = State(initialValue: .cast)
            case .sceneryPicker: _picking = State(initialValue: .set)
            case .creativeJournal: _tab = State(initialValue: .journal)
            case .stageEditor, .paperTigerIntroduction: break
            }
            return
        }
        #endif
        do { _archive = State(initialValue: try StudioFiles.load()) }
        catch {
            _archive = State(initialValue: StudioArchive())
            _issue = State(initialValue: tr("The saved draft could not be opened."))
        }
    }

    #if DEBUG && targetEnvironment(simulator)
    private static func screenshotArchive(for screen: AppStoreShots, featured: Story?) -> StudioArchive {
        var demo = StudioArchive()
        guard screen != .storyLibrary, screen != .paperTigerIntroduction,
              let featured else { return demo }

        demo.play = Play.from(featured)
        switch screen {
        case .stageEditor:
            demo.play.scenes[0].title = "The Lantern Seed glows"
            demo.play.scenes[0].light = .rose
            demo.play.scenes[0].actors[0].start.x = 0.30
            if let fox = StageArt.puppetNames.firstIndex(of: "Fox") {
                demo.play.scenes[0].actors.append(
                    Actor(puppet: fox, start: Pose(x: 0.51), end: Pose(x: 0.51, head: -12, right: -40)))
            }
        case .creativeJournal:
            var entry = JournalEntry(play: demo.play, hasDialogue: false)
            entry.date = Date(timeIntervalSince1970: 1_795_694_400) // November 26, 2026 at noon UTC
            demo.journal.append(entry)
        case .storyLibrary, .puppetPicker, .sceneryPicker, .paperTigerIntroduction:
            break
        }
        return demo
    }
    #endif

    private var play: Play { archive.play }
    private var scene: Scene { play.scenes[selected] }
    private var editable: Bool { !voice.isRecording && progress == nil && !askingPermission }
    private var pose: Pose? {
        guard scene.actors.indices.contains(actor) else { return nil }
        return moment == .start ? scene.actors[actor].start : scene.actors[actor].end
    }

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                header
                if tab == .stage && geo.size.width >= 820 {
                    HStack(alignment: .top, spacing: 24) {
                        ScrollView { VStack(alignment: .leading, spacing: 16) { stage; timeline }.padding(16) }
                            .frame(maxWidth: .infinity)
                            .accessibilityIdentifier("stageScroll")
                        ScrollView { inspector.padding(.top, 16).padding(.trailing, 22) }.frame(width: 325)
                            .accessibilityIdentifier("inspectorScroll")
                    }
                } else {
                    ScrollView {
                        Group {
                            switch tab {
                            case .stage:
                                VStack(alignment: .leading, spacing: 16) { stage; timeline; inspector }
                            case .stories: storyLibrary
                            case .journal: journal
                            }
                        }
                        .frame(maxWidth: 790)
                        .padding(16)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .accessibilityIdentifier("editorScroll")
                }
                tabBar
            }
        }
        .background {
            LinearGradient(colors: [panel, curtain, curtain], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .foregroundStyle(cream)
        .tint(gold)
        .onChange(of: archive) { before, after in
            #if DEBUG && targetEnvironment(simulator)
            // The seeded archive lives only in this Studio's state.
            if AppStoreShots.screen != nil { return }
            #endif
            do {
                try StudioFiles.save(after)
                let old = Set(before.play.scenes.compactMap(\.voice))
                let new = Set(after.play.scenes.compactMap(\.voice))
                for file in old.subtracting(new) {
                    if let url = try? StudioFiles.recording(file) { try? FileManager.default.removeItem(at: url) }
                }
            } catch { issue = tr("The studio could not save your changes.") }
        }
        .onChange(of: phase) { _, value in
            if value != .active { pause(); voice.stopRecording() }
        }
        .task(id: playing) {
            guard playing else { return }
            let start = ContinuousClock.now
            let offset = time
            while !Task.isCancelled && playing {
                let elapsed = start.duration(to: .now).components
                time = min(Double(play.duration), offset + Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18)
                syncVoice()
                if time >= Double(play.duration) { pause(); break }
                try? await Task.sleep(for: .milliseconds(42))
            }
        }
        .sheet(item: $picking) { value in picker(value).presentationDragIndicator(.visible) }
        .alert(appDisplayName, isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) {
            Button(tr("OK"), role: .cancel) { issue = nil }
            if issue == microphoneNotice {
                Button(tr("Open Settings")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        } message: { Text(issue ?? "") }
        .confirmationDialog(tr("Replace the current draft?"), isPresented: $replaceDraft, titleVisibility: .visible) {
            Button(tr("Start a new play"), role: .destructive, action: replacePlay)
            Button(tr("Cancel"), role: .cancel) {}
        } message: {
            Text(tr("Starting this play replaces the draft on your stage. Your journal entries stay."))
        }
    }

    private var header: some View {
        HStack(spacing: 11) {
            Image(systemName: "lamp.desk.fill")
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(gold)
                .frame(width: 37, height: 37)
                .background(TheatreInk.wine, in: RoundedRectangle(cornerRadius: 4))
                .accessibilityHidden(true)
            Text(verbatim: appDisplayName).font(.system(size: 29, weight: .semibold, design: .serif))
                .accessibilityIdentifier("brandTitle")
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if tab == .stage {
                Button(action: export) {
                    if let progress {
                        ProgressView(value: progress).frame(width: 56).accessibilityLabel(tr("Exporting movie"))
                    } else {
                        Label(tr("Export"), systemImage: "film")
                    }
                }
                .buttonStyle(GoldButton())
                .disabled(!editable)
                .accessibilityIdentifier("export")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var tabBar: some View {
        HStack(spacing: 6) {
            ForEach(StudioTab.allCases, id: \.self) { item in
                Button {
                    pause()
                    tab = item
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: item.icon).font(.system(size: 17, weight: .semibold))
                        Text(tr(item.rawValue)).font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(tab == item ? gold : cream.opacity(0.7))
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .overlay(alignment: .top) {
                        Rectangle().fill(tab == item ? gold : .clear).frame(width: 26, height: 2)
                    }
                }
                .buttonStyle(.plain)
                .disabled(!editable)
                .accessibilityAddTraits(tab == item ? .isSelected : [])
                .accessibilityIdentifier(item.rawValue)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(curtain)
        .overlay(alignment: .top) { Rectangle().fill(TheatreInk.rule).frame(height: 1) }
    }

    private var stage: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(play.name.isEmpty ? tr("Shadow theatre") : play.name)
                    .font(.system(.title, design: .serif).weight(.medium))
                    .accessibilityAddTraits(.isHeader)
                    .lineLimit(2)
                Spacer(minLength: 4)
                Text(tr(play.challenge ? "One shadow" : scene.framing.rawValue))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(gold)
                    .lineLimit(2)
            }
            theatre
            HStack(spacing: 10) {
                Button { playing ? pause() : beginPlayback() } label: {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 42, height: 42)
                        .background(gold, in: Circle()).foregroundStyle(curtain)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr(playing ? "Pause" : "Play"))
                .disabled(!editable)
                Slider(value: Binding(get: { time }, set: { pause(); time = $0 }),
                       in: 0...Double(play.duration))
                    .accessibilityLabel(tr("Playhead"))
                    .disabled(!editable)
                Text("\(clock(time)) / \(clock(Double(play.duration)))")
                    .font(.caption.monospacedDigit()).foregroundStyle(TheatreInk.dust)
                    .fixedSize()
            }
            if let exported {
                ShareLink(item: exported) {
                    Label(tr("Share finished movie"), systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(GoldButton())
                .accessibilityIdentifier("shareMovie")
                .disabled(!editable)
            }
            cueBar
            castCase
        }
    }

    private var theatre: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Rectangle().fill(TheatreInk.rule).frame(height: 1)
                Image(systemName: "diamond.fill").font(.system(size: 5)).foregroundStyle(gold)
                Rectangle().fill(TheatreInk.rule).frame(height: 1)
            }
            .padding(.horizontal, 12).frame(height: 14)
            .accessibilityHidden(true)
            GeometryReader { geo in
                let visible = play.scene(at: time)
                let border = geo.size.width * 0.06
                let cloth = CGSize(width: geo.size.width - 2 * border, height: geo.size.height)
                ZStack {
                    ZStack {
                        Image(uiImage: StageArt.frame(play: presentedPlay, time: time))
                            .resizable()
                            .accessibilityLabel(tr("Stage preview"))
                            .accessibilityIdentifier("stagePreview")
                            .accessibilityValue(play.scenes[visible.index].title)
                        if editable && !playing && visible.index == selected {
                            ForEach(Array(scene.actors.enumerated()), id: \.element.id) { index, item in
                                puppetPin(index: index, actor: item, progress: visible.progress, canvas: cloth)
                            }
                        }
                    }
                    .frame(width: cloth.width, height: cloth.height)
                    .coordinateSpace(name: "theatreCanvas")
                    HStack {
                        CurtainWing().frame(width: border)
                        Spacer()
                        CurtainWing(mirrored: true).frame(width: border)
                    }
                    .allowsHitTesting(false)
                }
                .environment(\.layoutDirection, .leftToRight)
            }
            .aspectRatio(16.0 / (9 * 0.88), contentMode: .fit)
            .clipped()
            HStack(spacing: 10) {
                ForEach(0..<9) { _ in
                    Circle().fill(gold.opacity(0.55)).frame(width: 2, height: 2)
                }
            }
            .frame(maxWidth: .infinity).frame(height: 10)
            .accessibilityHidden(true)
        }
        .background(TheatreInk.plum)
        .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(TheatreInk.rule) }
        .clipShape(RoundedRectangle(cornerRadius: 5))
    }

    private var presentedPlay: Play {
        guard let placement, scene.actors.indices.contains(placement.index) else { return play }
        var result = play
        if moment == .start { result.scenes[selected].actors[placement.index].start = placement.pose }
        else { result.scenes[selected].actors[placement.index].end = placement.pose }
        return result
    }

    private func puppetPin(index: Int, actor item: Actor, progress: Double, canvas: CGSize) -> some View {
        let current = placement?.index == index ? placement?.pose : nil
        let live = current ?? item.start.moving(to: item.end, fraction: progress)
        let point = StageArt.actorPosition(live, framing: scene.framing)
        let x = point.x / StageArt.size.width * canvas.width
        let y = (point.y + 28) / StageArt.size.height * canvas.height
        return Button {
            actor = index
            previewPose()
        } label: {
            ZStack {
                Circle().fill(curtain.opacity(0.78)).frame(width: 23, height: 23)
                Circle().strokeBorder(actor == index ? gold : cream.opacity(0.67), lineWidth: 1).frame(width: 23, height: 23)
                Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                    .font(.system(size: 9, weight: .bold)).foregroundStyle(actor == index ? gold : cream)
            }
            .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr(StageArt.puppetNames[item.puppet]))
        .accessibilityHint(tr("Drag to move the puppet on the stage."))
        .accessibilityIdentifier("puppetPin-\(index)")
        .accessibilityAddTraits(actor == index ? .isSelected : [])
        .simultaneousGesture(DragGesture(minimumDistance: 5, coordinateSpace: .named("theatreCanvas"))
            .onChanged { value in
                actor = index
                previewPose()
                placement = (index, movedPose(item, translation: value.translation, canvas: canvas))
            }
            .onEnded { value in
                let pose = movedPose(item, translation: value.translation, canvas: canvas)
                if moment == .start { archive.play.scenes[selected].actors[index].start = pose }
                else { archive.play.scenes[selected].actors[index].end = pose }
                placement = nil
            })
        .position(x: x, y: y)
    }

    private func movedPose(_ item: Actor, translation: CGSize, canvas: CGSize) -> Pose {
        var pose = moment == .start ? item.start : item.end
        let zoom = scene.framing == .close ? 1.27 : 1
        pose.x = (pose.x + translation.width / canvas.width / zoom).clamped(to: 0.14...0.86)
        pose.y = (pose.y + translation.height / canvas.height / zoom).clamped(to: 0.33...0.72)
        return pose
    }

    private var cueBar: some View {
        HStack(spacing: 8) {
            TextField(tr("On-screen title"), text: sceneField(\.title),
                      prompt: Text(tr("On-screen title")).foregroundStyle(TheatreInk.dust))
                .font(.callout)
                .padding(.leading, 9)
                .frame(minHeight: 40)
                .background(panel)
                .overlay { Rectangle().strokeBorder(TheatreInk.rule) }
                .submitLabel(.done)
                .accessibilityIdentifier("sceneTitle")
            Image(systemName: "lightbulb.max")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(gold)
                .accessibilityHidden(true)
            ForEach(StageLight.allCases, id: \.self) { light in
                let active = (scene.light ?? .amber) == light
                Button {
                    guard (scene.light ?? .amber) != light else { return }
                    sceneField(\.light).wrappedValue = light
                    TheatreSound.play(.lamp)
                } label: {
                    Circle().fill(Color(uiColor: StageArt.lamp(light))).frame(width: 16, height: 16)
                        .padding(4)
                        .overlay { Circle().strokeBorder(active ? cream : .clear, lineWidth: 1) }
                        .frame(width: 37, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr(light.rawValue))
                .accessibilityIdentifier("lamp-\(light)")
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .disabled(!editable)
    }

    private var castCase: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                sectionTitle("Puppet case")
                Spacer()
                Button { picking = .cast } label: { Label(tr("All puppets"), systemImage: "plus") }
                    .buttonStyle(StudioButton())
                    .disabled(scene.actors.count >= (play.challenge ? 1 : 4))
            }
            HStack(spacing: 0) {
                ForEach(0..<4) { index in
                    let selected = scene.actors.indices.contains(actor) && scene.actors[actor].puppet == index
                    Button { pickFromCase(index) } label: {
                        VStack(spacing: 0) {
                            Image(uiImage: StageArt.thumbnail(puppet: index))
                                .resizable().scaledToFit().frame(height: 45)
                                .background {
                                    Rectangle().fill(gold.opacity(selected ? 0.53 : 0.33))
                                        .frame(width: 46, height: 39)
                                }
                                .accessibilityHidden(true)
                            Text(tr(StageArt.puppetNames[index]))
                                .font(.caption2.weight(.medium)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity, minHeight: 65)
                        .foregroundStyle(selected ? gold : cream)
                        .background(selected ? TheatreInk.wine : .clear)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("case-\(index)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .disabled(castFull && !scene.actors.contains(where: { $0.puppet == index }))
                    if index < 3 { Rectangle().fill(TheatreInk.rule).frame(width: 1, height: 48) }
                }
            }
            .background {
                LinearGradient(colors: [TheatreInk.night, TheatreInk.plum, TheatreInk.wine], startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .bottom) {
                Rectangle().fill(gold.opacity(0.43)).frame(height: 2).allowsHitTesting(false)
            }
        }
        .disabled(!editable)
    }

    private var castFull: Bool { scene.actors.count >= (play.challenge ? 1 : 4) }

    private func pickFromCase(_ index: Int) {
        if let position = scene.actors.firstIndex(where: { $0.puppet == index }) {
            actor = position
            previewPose()
        } else {
            addPuppet(index)
        }
    }

    private func addPuppet(_ index: Int) {
        guard !castFull else { return }
        let positions = [0.35, 0.66, 0.51, 0.78]
        let x = positions[scene.actors.count]
        archive.play.scenes[selected].actors.append(
            Actor(puppet: index, start: Pose(x: x), end: Pose(x: x, head: -12, right: -40)))
        actor = scene.actors.count - 1
        previewPose()
        TheatreSound.play(.puppet)
    }

    private var timeline: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                sectionTitle("Timeline")
                Spacer()
                Button { addScene() } label: { Label(tr("Add scene"), systemImage: "plus") }
                    .buttonStyle(StudioButton()).disabled(!editable || play.scenes.count >= 12)
                    .accessibilityIdentifier("addScene")
            }
            ScrollViewReader { reader in
                ScrollView(.horizontal) {
                    VStack(spacing: 4) {
                        Perforations()
                        HStack(spacing: 6) {
                            ForEach(Array(play.scenes.enumerated()), id: \.element.id) { index, shot in
                                Button { select(index) } label: {
                                    FilmFrame(shot: shot, name: sceneLabel(index), duration: clock(Double(shot.seconds)),
                                              active: selected == index, shadow: play.challenge)
                                        .equatable()
                                }
                                .buttonStyle(.plain)
                                .id(shot.id)
                                .accessibilityIdentifier("film-\(index)")
                                .accessibilityAddTraits(selected == index ? .isSelected : [])
                            }
                        }
                        Perforations()
                    }
                    .padding(5)
                    .background(Color.black.opacity(0.38))
                }
                .scrollIndicators(.hidden)
                .onChange(of: selected) { _, value in
                    reader.scrollTo(play.scenes[value].id)
                }
            }
            .disabled(!editable)
        }
    }

    private var inspector: some View {
        VStack(alignment: .leading, spacing: 13) {
            sectionTitle(sceneLabel(selected), translated: true)
            if let story = stories.first(where: { $0.id == play.story }),
               let beat = scene.storyBeat, story.scenes.indices.contains(beat) {
                Text(story.scenes[beat]).font(.callout.italic()).foregroundStyle(gold)
            } else if let exercise = play.exercise {
                Text(tr(exercise.prompt)).font(.callout.italic()).foregroundStyle(gold)
            }
            Stepper(value: sceneField(\.seconds), in: 1...60) {
                LabeledContent(tr("Duration"), value: clock(Double(scene.seconds)))
            }.disabled(!editable)
            LabeledContent(tr("Camera")) {
                Picker(tr("Camera"), selection: sceneField(\.framing)) {
                    ForEach(Framing.allCases, id: \.self) { Text(tr($0.rawValue)).tag($0) }
                }.labelsHidden()
            }.disabled(!editable)
            Button { picking = .set } label: {
                Label(tr(StageArt.setNames[scene.set]), systemImage: "mountain.2")
            }.buttonStyle(StudioButton()).disabled(!editable)
            HStack {
                Button { move(-1) } label: { Label(tr("Move earlier"), systemImage: "arrow.left") }
                    .disabled(selected == 0)
                Button { move(1) } label: { Label(tr("Move later"), systemImage: "arrow.right") }
                    .disabled(selected == play.scenes.count - 1)
                Spacer(minLength: 0)
                Button(role: .destructive, action: deleteScene) {
                    Image(systemName: "trash")
                }
                .accessibilityLabel(tr("Delete scene"))
                .disabled(play.scenes.count <= 1)
            }.buttonStyle(StudioButton()).disabled(!editable)
            Divider()
            castEditor
            Divider()
            voiceEditor
            Divider()
            TextField(tr("Play name"), text: Binding(get: { play.name }, set: { archive.play.name = $0 }))
                .textFieldStyle(.roundedBorder)
                .disabled(!editable)
        }
        .padding(14)
        .background(panel.opacity(0.57))
        .overlay(alignment: .leading) { Rectangle().fill(TheatreInk.rule).frame(width: 1) }
    }

    private var castEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionTitle("Puppets")
                Spacer()
                Button { picking = .cast } label: { Label(tr("Add puppet"), systemImage: "plus") }
                    .buttonStyle(StudioButton())
                    .disabled(scene.actors.count >= (play.challenge ? 1 : 4))
            }
            if pose != nil {
                HStack {
                    Picker(tr("Puppet"), selection: Binding(get: { actor }, set: { actor = $0; previewPose() })) {
                        ForEach(Array(scene.actors.enumerated()), id: \.element.id) { index, item in
                            Text("\((index + 1).formatted(.number)). \(tr(StageArt.puppetNames[item.puppet]))").tag(index)
                        }
                    }
                    .labelsHidden()
                    Spacer()
                    Button(role: .destructive) {
                        archive.play.scenes[selected].actors.remove(at: actor)
                        actor = min(actor, max(0, scene.actors.count - 1))
                        previewPose()
                    } label: { Image(systemName: "xmark.circle") }
                    .accessibilityLabel(tr("Remove puppet"))
                }
                Picker(tr("Pose"), selection: Binding(get: { moment }, set: { moment = $0; previewPose() })) {
                    ForEach(Moment.allCases, id: \.self) { Text(tr($0.rawValue)).tag($0) }
                }.pickerStyle(.segmented)
                movement("Across stage", \.x, range: 0.14...0.86)
                movement("Height", \.y, range: 0.33...0.72)
                movement("Head", \.head, range: -70...70)
                movement("Left arm", \.left, range: -140...140)
                movement("Right arm", \.right, range: -140...140)
                if StageArt.hasTail(scene.actors[actor].puppet) {
                    movement("Tail", \.tail, range: -75...75)
                }
            }
        }
        .disabled(!editable)
    }

    private var voiceEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Voice")
            HStack {
                Button(action: record) {
                    Label(tr(voice.isRecording ? "Stop recording" : scene.voice == nil ? "Record dialogue" : "Record again"),
                          systemImage: voice.isRecording ? "stop.circle.fill" : "mic")
                }
                .buttonStyle(StudioButton())
                .disabled(progress != nil || askingPermission)
                .accessibilityIdentifier("recordVoice")
                if scene.voice != nil && !voice.isRecording {
                    Button(role: .destructive) {
                        pause()
                        archive.play.scenes[selected].voice = nil
                    } label: { Image(systemName: "trash") }
                    .accessibilityLabel(tr("Delete recording"))
                    .disabled(!editable)
                }
            }
            Text(tr(voice.isRecording ? "Recording this scene…" : scene.voice == nil ? "Voice is optional." : "Dialogue recorded. Play the scene to listen."))
                .font(.caption).foregroundStyle(cream.opacity(0.74))
        }
    }

    private var storyLibrary: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .firstTextBaseline) {
                Text(tr("Stories")).font(.system(.largeTitle, design: .serif))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    pendingExercise = nil
                    pendingStory = nil
                    replaceDraft = true
                } label: { Label(tr("Blank play"), systemImage: "plus") }
                    .buttonStyle(StudioButton())
            }
            if let featured = stories.first {
                let opening = featuredPreview(for: featured)
                ZStack(alignment: .bottomLeading) {
                    Image(uiImage: StageArt.frame(play: opening, time: 0))
                        .resizable().scaledToFit().accessibilityHidden(true)
                    LinearGradient(colors: [.clear, TheatreInk.night.opacity(0.94)],
                                   startPoint: .center, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(featured.title).font(.system(.title2, design: .serif).weight(.medium))
                        Button(tr("Stage this story")) { chooseStory(featured.id) }
                            .buttonStyle(GoldButton())
                            .accessibilityIdentifier("stageFeatured")
                    }
                    .padding(14)
                }
                .overlay { Rectangle().strokeBorder(TheatreInk.rule) }
            }
            VStack(alignment: .leading, spacing: 8) {
                Label(tr("One shadow"), systemImage: "circle.lefthalf.filled").font(.headline)
                    .foregroundStyle(gold)
                Text(tr("Tell a scene with one puppet. Try making it speak through movement."))
                    .font(.callout)
                ForEach(ShadowExercise.allCases, id: \.self) { exercise in
                    Button(tr(exercise.rawValue)) {
                        pendingExercise = exercise
                        pendingStory = nil
                        replaceDraft = true
                    }.buttonStyle(StudioButton())
                }
            }
            .padding(.leading, 14)
            .overlay(alignment: .leading) { Rectangle().fill(TheatreInk.rule).frame(width: 2) }
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(stories) { story in
                    DisclosureGroup {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(story.scenes.indices, id: \.self) { scene in
                                Text(story.scenes[scene]).font(.callout)
                            }
                            Button(tr("Stage this story")) { chooseStory(story.id) }.buttonStyle(GoldButton())
                        }.padding(.top, 12)
                    } label: {
                        Text(story.title).font(.system(.title3, design: .serif))
                    }
                    .padding(.vertical, 11)
                    Rectangle().fill(TheatreInk.rule).frame(height: 1)
                }
            }
        }
    }

    private func featuredPreview(for story: Story) -> Play {
        var opening = Play.from(story)
        #if DEBUG && targetEnvironment(simulator)
        if AppStoreShots.screen == .storyLibrary {
            // The featured card already shows the story title above its button.
            opening.scenes[0].title = ""
        }
        #endif
        return opening
    }

    private func chooseStory(_ index: Int) {
        pendingExercise = nil
        pendingStory = index
        replaceDraft = true
    }

    private var journal: some View {
        let earned = Set(archive.journal.flatMap(\.techniques)).union(archive.unlocked ?? [])
        return VStack(alignment: .leading, spacing: 18) {
            Text(tr("Creative journal")).font(.system(.largeTitle, design: .serif))
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 7) {
                ForEach([Technique.dialogue, .framing, .finish], id: \.self) { badge in
                    let active = earned.contains(badge)
                    VStack(spacing: 7) {
                        Image(systemName: active ? "seal.fill" : "seal")
                            .font(.title3).accessibilityHidden(true)
                        Text(tr(badge.rawValue))
                            .font(.caption.weight(.semibold))
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(active ? curtain : cream)
                    .frame(maxWidth: .infinity, minHeight: 75)
                    .padding(.horizontal, 4)
                    .background(active ? gold : TheatreInk.plum, in: TicketEdge())
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(tr(active ? "Earned" : "Locked"))
                }
            }
            if archive.journal.isEmpty {
                Text(tr("Export a play to add it to your journal.")).foregroundStyle(cream.opacity(0.78))
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(archive.journal.reversed()) { entry in
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(entry.name.isEmpty ? tr("Untitled play") : entry.name)
                                .font(.system(.title3, design: .serif))
                            Text(entry.date, format: .dateTime.day().month().year())
                                .font(.caption).foregroundStyle(TheatreInk.dust)
                            Text(entry.techniques.map { tr($0.rawValue) }.joined(separator: " · "))
                                .font(.callout).foregroundStyle(gold)
                        }
                        Spacer(minLength: 0)
                        Text(clock(Double(entry.duration))).font(.title2.monospacedDigit()).foregroundStyle(gold)
                    }
                    .padding(.vertical, 12)
                    Rectangle().fill(TheatreInk.rule).frame(height: 1)
                }
            }
        }
    }

    private func picker(_ type: Choice) -> some View {
        let names = type == .cast ? StageArt.puppetNames : StageArt.setNames
        return NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), spacing: 10)], spacing: 10) {
                    ForEach(names.indices, id: \.self) { index in
                        Button {
                            if type == .cast { addPuppet(index) }
                            else { archive.play.scenes[selected].set = index }
                            previewPose()
                            picking = nil
                        } label: {
                            VStack(spacing: 4) {
                                Image(uiImage: type == .cast ? StageArt.thumbnail(puppet: index) :
                                        StageArt.frame(scene: Scene(set: index), progress: 0, shadow: false))
                                    .resizable().aspectRatio(contentMode: .fit)
                                    .frame(height: type == .cast ? 81 : 59)
                                    .accessibilityHidden(true)
                                Text(tr(names[index])).font(.footnote.weight(.semibold)).multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, minHeight: 100).padding(5)
                            .background(panel, in: RoundedRectangle(cornerRadius: 10))
                        }.buttonStyle(.plain)
                    }
                }.padding(16)
            }
            .background(curtain)
            .navigationTitle(tr(type == .cast ? "Puppets" : "Scenery"))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(tr("Close")) { picking = nil } } }
        }.tint(gold)
    }

    private func sectionTitle(_ title: String, translated: Bool = false) -> some View {
        Text(translated ? title : tr(title))
            .font(.system(.headline, design: .serif))
            .accessibilityAddTraits(.isHeader)
    }

    private func movement(_ label: String, _ path: WritableKeyPath<Pose, Double>,
                          range: ClosedRange<Double>) -> some View {
        let value = Binding<Double>(get: { pose?[keyPath: path] ?? range.lowerBound }, set: { value in
            guard scene.actors.indices.contains(actor) else { return }
            if moment == .start { archive.play.scenes[selected].actors[actor].start[keyPath: path] = value }
            else { archive.play.scenes[selected].actors[actor].end[keyPath: path] = value }
            previewPose()
        })
        return HStack {
            Text(tr(label)).font(.caption).frame(width: 86, alignment: .leading)
            Slider(value: value, in: range).accessibilityLabel(tr(label))
        }
    }

    private func sceneField<Value>(_ path: WritableKeyPath<Scene, Value>) -> Binding<Value> {
        Binding(get: { scene[keyPath: path] }, set: { value in
            guard editable else { return }
            let previousFraming = scene.framing
            archive.play.scenes[selected][keyPath: path] = value
            if scene.framing != previousFraming { archive.unlock(.framing) }
            previewPose()
        })
    }

    private func sceneLabel(_ index: Int) -> String { StudioLocale.sceneLabel(index + 1) }

    private func clock(_ offset: Double) -> String { StudioLocale.timecode(Int(offset)) }

    private func beginPlayback() {
        if time >= Double(play.duration) { time = 0 }
        if time < 0.02 && play.scenes[0].voice == nil {
            TheatreSound.play(.curtain)
        }
        playing = true
        syncVoice()
    }

    private func syncVoice() {
        let point = play.scene(at: time)
        guard voiceScene != point.index else { return }
        voiceScene = point.index
        voice.play(play.scenes[point.index].voice, offset: time - Double(play.elapsed(before: point.index)))
    }

    private func pause() {
        playing = false
        voiceScene = nil
        voice.stopPlayback()
    }

    private func select(_ index: Int) {
        pause()
        selected = index
        placement = nil
        actor = 0
        moment = .start
        time = Double(play.elapsed(before: index))
    }

    private func previewPose() {
        pause()
        let offset = moment.fraction * max(0, Double(scene.seconds) - 0.00001)
        time = Double(play.elapsed(before: selected)) + offset
    }

    private func addScene() {
        var next = scene
        next.id = UUID()
        next.title = ""
        next.voice = nil
        next.storyBeat = nil
        for index in next.actors.indices {
            next.actors[index].id = UUID()
            next.actors[index].start = next.actors[index].end
        }
        archive.play.scenes.insert(next, at: selected + 1)
        select(selected + 1)
    }

    private func deleteScene() {
        archive.play.scenes.remove(at: selected)
        select(min(selected, play.scenes.count - 1))
    }

    private func move(_ step: Int) {
        archive.play.scenes.swapAt(selected, selected + step)
        select(selected + step)
    }

    private func replacePlay() {
        if let pendingExercise {
            var play = Play(challenge: true, exercise: pendingExercise)
            play.scenes[0].set = pendingExercise.set
            archive.play = play
        } else if let story = stories.first(where: { $0.id == pendingStory }) {
            archive.play = Play.from(story)
        } else {
            archive.play = Play()
        }
        exported = nil
        select(0)
        tab = .stage
    }

    private func record() {
        #if DEBUG && targetEnvironment(simulator)
        if AppStoreShots.screen != nil { return }
        #endif
        if voice.isRecording { voice.stopRecording(); return }
        pause()
        let id = scene.id
        askingPermission = true
        Task {
            let allowed = await AVAudioApplication.requestRecordPermission()
            askingPermission = false
            guard allowed else {
                issue = microphoneNotice
                return
            }
            guard UIApplication.shared.applicationState != .background else { return }
            do {
                try voice.record(seconds: scene.seconds) { file in
                    guard let file else { issue = tr("The dialogue could not be recorded."); return }
                    if let index = play.scenes.firstIndex(where: { $0.id == id }) {
                        archive.play.scenes[index].voice = file
                        archive.unlock(.dialogue)
                    }
                }
            } catch { issue = tr("The dialogue could not be recorded.") }
        }
    }

    private func export() {
        pause()
        let snapshot = play
        progress = 0
        Task {
            defer { progress = nil }
            do {
                let result = try await Movie.export(snapshot) { progress = $0 }
                archive.journal.append(JournalEntry(play: snapshot, hasDialogue: result.hasDialogue))
                exported = result.url
                select(0)
            } catch { issue = tr("The movie could not be exported. Your draft is saved.") }
        }
    }
}

private struct GoldButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.subheadline.weight(.bold)).padding(.horizontal, 13).padding(.vertical, 10)
            .foregroundStyle(curtain)
            .background(gold.opacity(configuration.isPressed ? 0.75 : 1), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct StudioButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.subheadline.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 8)
            .foregroundStyle(enabled ? gold : cream.opacity(0.42))
            .background(gold.opacity(configuration.isPressed ? 0.2 : 0.08), in: RoundedRectangle(cornerRadius: 9))
    }
}

private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        min(range.upperBound, max(range.lowerBound, self))
    }
}
