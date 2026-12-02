import Foundation

let appDisplayName = "Tig Rapaw"

enum StudioLocale {
    static let base = "en-US"
    static let supported = [
        base, "en-GB", "en-CA", "fr-CA", "en-AU", "de-DE", "fr-FR", "it-IT", "nl-NL",
        "ja-JP", "ko-KR", "sv-SE", "da-DK", "nb-NO", "fi-FI", "ar-SA", "zh-Hant", "pt-BR"
    ]

    // Respect the system's app-language override as well as the ordered device language preferences.
    static let active: String = {
        #if DEBUG && targetEnvironment(simulator)
        if AppStoreShots.screen != nil { return base }
        #endif
        return Bundle.main.preferredLocalizations.first.flatMap {
            supported.contains($0) ? $0 : nil
        } ?? base
    }()

    static func resolve(_ preferences: [String]) -> String {
        Bundle.preferredLocalizations(from: supported, forPreferences: preferences).first ?? base
    }

    static func interfaceTag(for locale: String) -> String {
        switch locale {
        case "en-CA", "en-AU": "en-GB"
        case "fr-CA": "fr-FR"
        default: locale
        }
    }

    static func storyTag(for locale: String) -> String {
        switch locale {
        case "en-CA": "en-US"
        case "fr-CA": "fr-FR"
        default: locale
        }
    }

    static func interfaceBundle(for locale: String) -> Bundle? {
        Bundle.main.url(forResource: interfaceTag(for: locale), withExtension: "lproj").flatMap(Bundle.init(url:))
    }

    static var formattingLocale: Locale {
        #if DEBUG && targetEnvironment(simulator)
        if AppStoreShots.screen != nil { return Locale(identifier: base) }
        #endif
        return .autoupdatingCurrent
    }

    static func sceneLabel(_ number: Int, locale: Locale = StudioLocale.formattingLocale) -> String {
        String(format: tr("Scene %lld"), locale: locale, Int64(number))
    }

    static func timecode(_ seconds: Int, locale: Locale = StudioLocale.formattingLocale) -> String {
        String(format: "%lld:%02lld", locale: locale, Int64(seconds / 60), Int64(seconds % 60))
    }

    fileprivate static let interface = interfaceBundle(for: active)
    fileprivate static let baseInterface = interfaceBundle(for: base)
}

func tr(_ key: String) -> String {
    let fallback = StudioLocale.baseInterface?.localizedString(forKey: key, value: key, table: nil) ?? key
    return StudioLocale.interface?.localizedString(forKey: key, value: fallback, table: nil) ?? fallback
}

struct Pose: Codable, Equatable {
    var x: Double
    var y: Double = 0.62
    var head: Double = 0
    var left: Double = 8
    var right: Double = -8
    var tail: Double = 0

    func moving(to end: Self, fraction: Double) -> Self {
        func mix(_ a: Double, _ b: Double) -> Double { a + (b - a) * fraction }
        return .init(x: mix(x, end.x), y: mix(y, end.y), head: mix(head, end.head),
                     left: mix(left, end.left), right: mix(right, end.right), tail: mix(tail, end.tail))
    }
}

struct Actor: Codable, Identifiable, Equatable {
    var id = UUID()
    var puppet: Int
    var start: Pose
    var end: Pose
}

enum Framing: String, Codable, CaseIterable {
    case wide = "Wide shot"
    case close = "Close-up"
}

enum StageLight: String, Codable, CaseIterable {
    case amber = "Amber light"
    case rose = "Rose light"
    case moon = "Moonlight"
}

struct Scene: Codable, Identifiable, Equatable {
    var id = UUID()
    var seconds = 20
    var set = 0
    var framing = Framing.wide
    var title = ""
    var actors: [Actor] = []
    var voice: String?
    var storyBeat: Int?
    var light: StageLight?
}

enum ShadowExercise: String, Codable, CaseIterable {
    case leaf = "Catch a falling leaf"
    case crossing = "Signal from the bridge"
    case echo = "Listen for a knock"

    var prompt: String {
        switch self {
        case .leaf: "A leaf floats just out of reach. Show how your puppet tries to catch it."
        case .crossing: "Someone waits across the bridge. Invent a signal with one puppet."
        case .echo: "A knock comes from inside the cave. Show what your puppet hears with a change of pose."
        }
    }

    var set: Int {
        switch self {
        case .leaf: 0
        case .crossing: 1
        case .echo: 6
        }
    }
}

struct Play: Codable, Equatable {
    var name = ""
    var scenes = [Scene(actors: [
        Actor(puppet: 0, start: Pose(x: 0.37), end: Pose(x: 0.48, head: -12, right: -40))
    ])]
    var story: Int?
    var challenge = false
    var exercise: ShadowExercise?

    var duration: Int { scenes.reduce(0) { $0 + $1.seconds } }

    func scene(at time: Double) -> (index: Int, progress: Double) {
        var time = max(0, time)
        for (index, scene) in scenes.enumerated() {
            if time < Double(scene.seconds) || index == scenes.count - 1 {
                return (index, min(1, time / Double(scene.seconds)))
            }
            time -= Double(scene.seconds)
        }
        return (0, 0)
    }

    func elapsed(before index: Int) -> Int {
        scenes.prefix(index).reduce(0) { $0 + $1.seconds }
    }

    static func from(_ story: Story) -> Self {
        let sets = [story.set, (story.set + 1) % StageArt.setNames.count, story.set]
        return Play(name: story.title, scenes: sets.enumerated().map { scene, set in
            Scene(set: set, framing: scene == 1 ? .close : .wide,
                  title: scene == 0 ? story.title : "",
                  actors: [Actor(puppet: 0, start: Pose(x: 0.34), end: Pose(x: 0.52, head: -10, right: -35)),
                           Actor(puppet: story.partner, start: Pose(x: 0.67), end: Pose(x: 0.64, head: 12, left: 28))], storyBeat: scene)
        }, story: story.id)
    }
}

enum Technique: String, Codable, CaseIterable {
    case dialogue = "First dialogue"
    case framing = "Change of shot"
    case finish = "Finished play"
    case shadow = "One shadow"
    case motion = "Joint movement"
    case titles = "On-screen titles"
}

struct JournalEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var date = Date()
    var duration: Int
    var techniques: [Technique]

    init(play: Play, hasDialogue: Bool) {
        name = play.name
        duration = play.duration
        techniques = [.finish]
        if hasDialogue { techniques.append(.dialogue) }
        if Set(play.scenes.map(\.framing)).count > 1 { techniques.append(.framing) }
        if play.challenge && play.scenes.allSatisfy({ $0.actors.count == 1 }) { techniques.append(.shadow) }
        if play.scenes.contains(where: { $0.actors.contains {
            $0.start.head != $0.end.head || $0.start.left != $0.end.left ||
                $0.start.right != $0.end.right || $0.start.tail != $0.end.tail
        } }) { techniques.append(.motion) }
        if play.scenes.contains(where: { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            techniques.append(.titles)
        }
    }
}

struct StudioArchive: Codable, Equatable {
    var play = Play()
    var journal: [JournalEntry] = []
    var unlocked: Set<Technique>?

    mutating func unlock(_ technique: Technique) {
        unlocked = (unlocked ?? []).union([technique])
    }
}

enum StudioFiles {
    static func directory() throws -> URL {
        let root = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                               appropriateFor: nil, create: true).appendingPathComponent("TigRapaw")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    static func draft() throws -> URL { try directory().appendingPathComponent("studio.json") }

    static func load() throws -> StudioArchive {
        let url = try draft()
        guard FileManager.default.fileExists(atPath: url.path) else { return StudioArchive() }
        return try JSONDecoder().decode(StudioArchive.self, from: Data(contentsOf: url))
    }

    static func save(_ archive: StudioArchive) throws {
        try JSONEncoder().encode(archive).write(to: draft(), options: .atomic)
    }

    static func recording(_ name: String) throws -> URL {
        try directory().appendingPathComponent(name)
    }
}

struct Story: Codable, Identifiable {
    let id: Int
    var title: String
    var set: Int
    var partner: Int
    var scenes: [String]

    static func resource(for locale: String) -> URL? {
        Bundle.main.url(forResource: "Stories-\(StudioLocale.storyTag(for: locale))", withExtension: "json")
    }

    static func load(locale: String = StudioLocale.active) -> [Story] {
        let localized = resource(for: locale)
        guard let url = localized ?? Bundle.main.url(forResource: "Stories-\(StudioLocale.base)", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let stories = try? JSONDecoder().decode([Story].self, from: data) else { return [] }
        return stories
    }
}
