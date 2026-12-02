import AVFoundation
import CryptoKit
import Darwin
import XCTest
@testable import TigRapaw

final class StudioTests: XCTestCase {
    @MainActor
    func testCanonicalNameInBundleAndLaunchScreen() throws {
        let expected: [UInt8] = [84, 105, 103, 32, 82, 97, 112, 97, 119]
        XCTAssertEqual(Array(appDisplayName.utf8), expected)
        for key in ["CFBundleDisplayName", "CFBundleName"] {
            XCTAssertEqual(Array(try XCTUnwrap(Bundle.main.infoDictionary?[key] as? String).utf8), expected)
        }
        for language in StudioLocale.supported {
            let resource = try XCTUnwrap(Bundle.main.url(forResource: "InfoPlist", withExtension: "strings",
                                                        subdirectory: nil, localization: language))
            let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: resource),
                                                                    options: [], format: nil)
            let entries = try XCTUnwrap(plist as? [String: String])
            for key in ["CFBundleDisplayName", "CFBundleName"] {
                XCTAssertEqual(Array(try XCTUnwrap(entries[key]).utf8), expected, "\(language): \(key)")
            }
        }
        let controller = try XCTUnwrap(UIStoryboard(name: "LaunchScreen", bundle: nil).instantiateInitialViewController())
        let labels = controller.view.subviews.compactMap { ($0 as? UILabel)?.text }
        XCTAssertEqual(labels.map { Array($0.utf8) }, [expected])
    }

    func testLocaleNegotiationAndBundleParity() throws {
        for locale in StudioLocale.supported {
            XCTAssertTrue(Bundle.main.localizations.contains(locale), locale)
            XCTAssertEqual(StudioLocale.resolve([locale]), locale)
        }
        let examples: [(languages: [String], expected: String)] = [
            (["en"], "en-US"), (["en-NZ"], "en-AU"), (["de"], "de-DE"), (["de-CH"], "de-DE"),
            (["fr"], "fr-FR"), (["fr-BE"], "fr-FR"), (["it-CH"], "it-IT"), (["no-NO"], "nb-NO"),
            (["zh-TW"], "zh-Hant"), (["zh-CN"], "en-US"), (["ru-RU"], "en-US"),
            (["es-MX"], "en-US"), (["es-MX", "ja-JP"], "ja-JP"), ([], "en-US")
        ]
        for (languages, expected) in examples {
            XCTAssertEqual(StudioLocale.resolve(languages), expected, languages.joined(separator: ", "))
        }

        func translations(_ locale: String) throws -> [String: String] {
            let resource = try XCTUnwrap(StudioLocale.interfaceBundle(for: locale)?
                .url(forResource: "Localizable", withExtension: "strings"))
            return try XCTUnwrap(PropertyListSerialization.propertyList(
                from: Data(contentsOf: resource), options: [], format: nil
            ) as? [String: String])
        }
        let baseline = try translations(StudioLocale.base)
        for locale in StudioLocale.supported {
            let copy = try translations(locale)
            XCTAssertEqual(Set(copy.keys), Set(baseline.keys), locale)
            XCTAssertTrue(copy.values.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
            XCTAssertTrue(copy["Scene %lld"]?.contains("%lld") == true, locale)
        }
        XCTAssertEqual(try translations("de-DE")["Shadow theatre"], "Schattentheater")
        XCTAssertEqual(try translations("ja-JP")["Shadow theatre"], "影絵劇場")
        XCTAssertEqual(StudioLocale.timecode(65, locale: Locale(identifier: "en-US")), "1:05")
        XCTAssertEqual(StudioLocale.timecode(65, locale: Locale(identifier: "ja-JP")), "1:05")
    }

    @MainActor
    func testLibraryCoversAllLocalesAndArtwork() throws {
        let example = Story.load(locale: StudioLocale.base)
        for language in StudioLocale.supported {
            let resource = try XCTUnwrap(Story.resource(for: language))
            let entries = try JSONDecoder().decode([Story].self, from: Data(contentsOf: resource))
            XCTAssertEqual(entries.count, 40, language)
            XCTAssertEqual(entries.map(\.id), Array(0..<40), language)
            XCTAssertEqual(entries.map(\.set), example.map(\.set), language)
            XCTAssertEqual(entries.map(\.partner), example.map(\.partner), language)
            XCTAssertEqual(Set(entries.map(\.title)).count, 40, language)
            XCTAssertEqual(Set(entries.map(\.set)), Set(StageArt.setNames.indices))
            for story in entries {
                XCTAssertEqual(story.scenes.count, 3)
                XCTAssertTrue(story.scenes.last?.hasSuffix("?") == true || story.scenes.last?.hasSuffix("؟") == true ||
                              story.scenes.last?.hasSuffix("？") == true)
                XCTAssertTrue(StageArt.puppetNames.indices.contains(story.partner))
            }
        }
        XCTAssertEqual(Story.load(locale: "de-DE").first?.title, "Der Laternensamen")
        XCTAssertEqual(Story.load(locale: "ja-JP").first?.title, "ランタンの種")
        let cast = try StageArt.puppetNames.indices.map {
            SHA256.hash(data: try XCTUnwrap(StageArt.thumbnail(puppet: $0).pngData()))
        }
        XCTAssertEqual(cast.count, 24)
        XCTAssertEqual(Set(cast).count, 24)
        let sets = try StageArt.setNames.indices.map {
            SHA256.hash(data: try XCTUnwrap(StageArt.frame(scene: Scene(set: $0), progress: 0, shadow: false).pngData()))
        }
        XCTAssertEqual(sets.count, 12)
        XCTAssertEqual(Set(sets).count, 12)
    }

    @MainActor
    func testMinuteMovieMatchesPreviewAndHasNoAudioTrack() async throws {
        let story = try XCTUnwrap(Story.load().first)
        var play = Play.from(story)
        play.scenes[0].title = "The Lantern Seed"
        play.scenes[1].title = "¿Luz? 影子 ظل"
        play.scenes[2].title = "What happens next?"
        play.scenes[1].light = .rose
        play.scenes[2].light = .moon
        let point = play.scene(at: 25)
        XCTAssertEqual(point.index, 1)
        XCTAssertEqual(point.progress, 0.25)
        let result = try await Movie.export(play) { _ in }
        defer { try? FileManager.default.removeItem(at: result.url.deletingLastPathComponent()) }
        let asset = AVURLAsset(url: result.url)
        let duration = try await asset.load(.duration)
        let audio = try await asset.loadTracks(withMediaType: .audio)
        XCTAssertEqual(duration.seconds, 60, accuracy: 1.0 / 24)
        XCTAssertTrue(audio.isEmpty)
        XCTAssertFalse(result.hasDialogue)
        XCTAssertEqual(result.url.lastPathComponent, "Tig Rapaw.mp4")

        let generator = AVAssetImageGenerator(asset: asset)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        for second in [2, 25, 59] {
            let frame = try await generator.image(at: CMTime(seconds: Double(second), preferredTimescale: 24)).image
            let preview = try XCTUnwrap(StageArt.frame(play: play, time: Double(second)).cgImage)
            XCTAssertEqual(frame.width, preview.width)
            XCTAssertEqual(frame.height, preview.height)
            let decoded = try pixels(frame)
            let expected = try pixels(preview)
            XCTAssertLessThan(distance(decoded, expected, region: 175..<407), 4, "Puppets and scenery at \(second)s")
            let titleDistance = distance(decoded, expected, region: 446..<510)
            XCTAssertLessThan(titleDistance, 4, "Title at \(second)s")
            var noTitle = play
            noTitle.scenes[play.scene(at: Double(second)).index].title = ""
            let clean = try XCTUnwrap(StageArt.frame(play: noTitle, time: Double(second)).cgImage)
            XCTAssertGreaterThan(distance(decoded, try pixels(clean), region: 446..<510), titleDistance + 1.4)
            if second == 25 {
                let image = XCTAttachment(image: UIImage(cgImage: frame))
                image.name = "Exported frame at 25 seconds"
                image.lifetime = .keepAlways
                add(image)
                let still = XCTAttachment(image: UIImage(cgImage: preview))
                still.name = "Preview at 25 seconds"
                still.lifetime = .keepAlways
                add(still)
            }
        }
        let attachment = XCTAttachment(contentsOfFile: result.url, uniformTypeIdentifier: "public.mpeg-4")
        attachment.name = "60-second play"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    #if targetEnvironment(simulator)
    @MainActor
    func testNetworkBlockedMinuteExport() async throws {
        // Restrict only this Simulator test process. Keep local IPC available for XCTest and AVFoundation.
        guard let library = dlopen("/usr/lib/system/libsystem_sandbox.dylib", RTLD_NOW) else {
            throw XCTSkip("The Simulator runtime does not expose a process sandbox.")
        }
        defer { dlclose(library) }
        guard let symbol = dlsym(library, "sandbox_init") else {
            throw XCTSkip("The Simulator runtime does not expose a process sandbox.")
        }
        typealias InstallSandbox = @convention(c) (UnsafePointer<CChar>, UInt64,
            UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32
        let install = unsafeBitCast(symbol, to: InstallSandbox.self)
        let policy = "(version 1) (allow default) (deny network-outbound (remote ip))"
        var message: UnsafeMutablePointer<CChar>?
        if install(policy, 0, &message) != 0 {
            let reason = message.map { String(cString: $0) } ?? "Unknown error"
            if let message, let freeSymbol = dlsym(library, "sandbox_free_error") {
                typealias FreeError = @convention(c) (UnsafeMutablePointer<CChar>) -> Void
                unsafeBitCast(freeSymbol, to: FreeError.self)(message)
            }
            throw XCTSkip("Could not isolate the test process: \(reason)")
        }
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        XCTAssertGreaterThanOrEqual(fd, 0)
        guard fd >= 0 else { return }
        defer { close(fd) }
        var remote = sockaddr_in()
        remote.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        remote.sin_family = sa_family_t(AF_INET)
        remote.sin_port = UInt16(443).bigEndian
        // TEST-NET-1 is reserved documentation space. A blocked connect sends no packet.
        XCTAssertEqual(inet_pton(AF_INET, "192.0.2.1", &remote.sin_addr), 1)
        XCTAssertGreaterThanOrEqual(fcntl(fd, F_SETFL, O_NONBLOCK), 0)
        let attempt = withUnsafePointer(to: &remote) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        let error = errno
        XCTAssertEqual(attempt, -1)
        XCTAssertTrue(error == EPERM || error == EACCES, "Expected network policy denial, got \(error)")
        guard attempt == -1, error == EPERM || error == EACCES else { return }

        let story = try XCTUnwrap(Story.load().first)
        let play = Play.from(story)
        let movie = try await Movie.export(play) { _ in }
        defer { try? FileManager.default.removeItem(at: movie.url.deletingLastPathComponent()) }
        let duration = try await AVURLAsset(url: movie.url).load(.duration)
        XCTAssertEqual(duration.seconds, 60, accuracy: 1.0 / 24)
    }
    #endif

    @MainActor
    func testSceneAudioCompositionAndJournal() async throws {
        let voiceURL = try StudioFiles.recording(UUID().uuidString + ".m4a")
        defer { try? FileManager.default.removeItem(at: voiceURL) }
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 22_050))
        buffer.frameLength = 22_050
        let samples = try XCTUnwrap(buffer.floatChannelData?[0])
        for frame in 0..<Int(buffer.frameLength) { samples[frame] = sin(Float(frame) * 0.06269) * 0.2 }
        // Recording produces AAC. The fixture uses the same codec as the microphone path.
        try writeAAC(buffer, to: voiceURL)
        let play = Play(name: "Moon", scenes: [
            Scene(seconds: 1), Scene(seconds: 1, framing: .close, title: "Moon", voice: voiceURL.lastPathComponent)
        ])
        let result = try await Movie.export(play) { _ in }
        defer { try? FileManager.default.removeItem(at: result.url.deletingLastPathComponent()) }
        let asset = AVURLAsset(url: result.url)
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        let track = try XCTUnwrap(tracks.first)
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true
        ])
        reader.add(output)
        XCTAssertTrue(reader.startReading())
        var firstAudible: Double?
        var lastAudible: Double?
        while let sample = output.copyNextSampleBuffer() {
            guard let block = sample.dataBuffer, block.dataLength >= MemoryLayout<Float>.size else { continue }
            var frames = [Float](repeating: 0, count: block.dataLength / MemoryLayout<Float>.size)
            let status = frames.withUnsafeMutableBytes { bytes in
                CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: bytes.count,
                                           destination: bytes.baseAddress!)
            }
            XCTAssertEqual(status, kCMBlockBufferNoErr)
            let start = sample.presentationTimeStamp.seconds
            for (index, value) in frames.enumerated() where abs(value) > 0.02 {
                let time = start + Double(index) / 44_100
                if firstAudible == nil { firstAudible = time }
                lastAudible = time
            }
        }
        XCTAssertEqual(try XCTUnwrap(firstAudible), 1, accuracy: 0.03)
        XCTAssertEqual(try XCTUnwrap(lastAudible), 1.5, accuracy: 0.03)
        XCTAssertTrue(result.hasDialogue)
        XCTAssertEqual(result.url.lastPathComponent, "Tig Rapaw.mp4")
        let entry = JournalEntry(play: play, hasDialogue: result.hasDialogue)
        XCTAssertEqual(entry.duration, 2)
        XCTAssertEqual(Set(entry.techniques), [.finish, .dialogue, .framing, .titles])
        var archive = StudioArchive(play: play, journal: [entry])
        archive.unlock(.framing)
        archive.unlock(.dialogue)
        let data = try JSONEncoder().encode(archive)
        XCTAssertEqual(try JSONDecoder().decode(StudioArchive.self, from: data), archive)
        XCTAssertEqual(archive.unlocked, [.framing, .dialogue])
    }

    @MainActor
    func testLanternPlayExportsSpeechAndTitle() async throws {
        for cue in TheatreSound.Cue.allCases {
            let resource = try XCTUnwrap(TheatreSound.resource(for: cue))
            let file = try AVAudioFile(forReading: resource)
            XCTAssertGreaterThan(file.length, 0)
        }

        let sample = try XCTUnwrap(Bundle(for: StudioTests.self).url(
            forResource: "lantern-dialogue", withExtension: "m4a", subdirectory: "Fixtures"))
        let recordedLine = try StudioFiles.recording(UUID().uuidString + ".m4a")
        try FileManager.default.copyItem(at: sample, to: recordedLine)
        defer { try? FileManager.default.removeItem(at: recordedLine) }

        let story = try XCTUnwrap(Story.load(locale: "en-US").first)
        var play = Play.from(story)
        play.scenes[0].title = "The Lantern Seed"
        play.scenes[1].title = "Which door should we open?"
        play.scenes[1].light = .rose
        play.scenes[1].voice = recordedLine.lastPathComponent
        let result = try await Movie.export(play) { _ in }
        defer { try? FileManager.default.removeItem(at: result.url.deletingLastPathComponent()) }
        let asset = AVURLAsset(url: result.url)
        let duration = try await asset.load(.duration)
        XCTAssertEqual(duration.seconds, 60, accuracy: 1.0 / 24)
        XCTAssertTrue(result.hasDialogue)

        let tracks = try await asset.loadTracks(withMediaType: .audio)
        let track = try XCTUnwrap(tracks.first)
        let reader = try AVAssetReader(asset: asset)
        reader.timeRange = CMTimeRange(start: CMTime(seconds: 21, preferredTimescale: 24),
                                       duration: CMTime(seconds: 2, preferredTimescale: 24))
        let audio = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true
        ])
        reader.add(audio)
        XCTAssertTrue(reader.startReading())
        var peak: Float = 0
        while let buffer = audio.copyNextSampleBuffer(), let bytes = buffer.dataBuffer {
            var samples = [Float](repeating: 0, count: bytes.dataLength / MemoryLayout<Float>.size)
            samples.withUnsafeMutableBytes { region in
                guard let address = region.baseAddress else { return }
                CMBlockBufferCopyDataBytes(bytes, atOffset: 0, dataLength: region.count, destination: address)
            }
            peak = max(peak, samples.reduce(Float.zero) { max($0, abs($1)) })
        }
        XCTAssertGreaterThan(peak, 0.025)

        let generator = AVAssetImageGenerator(asset: asset)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        let actual = try await generator.image(at: CMTime(seconds: 22, preferredTimescale: 24)).image
        let preview = try XCTUnwrap(StageArt.frame(play: play, time: 22).cgImage)
        let decoded = try pixels(actual)
        let titled = distance(decoded, try pixels(preview), region: 446..<510)
        XCTAssertLessThan(titled, 4)
        play.scenes[1].title = ""
        let clean = try XCTUnwrap(StageArt.frame(play: play, time: 22).cgImage)
        XCTAssertGreaterThan(distance(decoded, try pixels(clean), region: 446..<510), titled + 1.4)

        let attachment = XCTAttachment(contentsOfFile: result.url, uniformTypeIdentifier: "public.mpeg-4")
        attachment.name = "The Lantern Seed with spoken dialogue"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func writeAAC(_ buffer: AVAudioPCMBuffer, to url: URL) throws {
        let file = try AVAudioFile(forWriting: url, settings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 1
        ])
        try file.write(from: buffer)
    }

    private func pixels(_ image: CGImage) throws -> [UInt8] {
        let width = image.width
        let height = image.height
        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        let color = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        try rgba.withUnsafeMutableBytes { bytes in
            let context = try XCTUnwrap(CGContext(data: bytes.baseAddress, width: width, height: height,
                                                  bitsPerComponent: 8, bytesPerRow: width * 4,
                                                  space: color,
                                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return rgba
    }

    private func distance(_ a: [UInt8], _ b: [UInt8], region: Range<Int>) -> Double {
        var difference = 0
        for y in region {
            for x in stride(from: 0, to: 960, by: 3) {
                for channel in 0..<3 {
                    let i = (y * 960 + x) * 4 + channel
                    difference += abs(Int(a[i]) - Int(b[i]))
                }
            }
        }
        return Double(difference) / Double(region.count * 960)
    }
}
