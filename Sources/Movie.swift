import AVFoundation
import UIKit

@MainActor
enum Movie {
    struct Result {
        let url: URL
        let hasDialogue: Bool
    }

    private enum Failure: Error { case video, audio }

    static func export(_ play: Play, progress: (Double) -> Void) async throws -> Result {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let silent = directory.appendingPathComponent("Picture.mp4")
        let output = directory.appendingPathComponent("\(appDisplayName).mp4")
        do {
            try await writeVideo(play, to: silent, progress: progress)
            let voices = play.scenes.enumerated().compactMap { index, scene -> (Int, Int, URL)? in
                guard let name = scene.voice, let url = try? StudioFiles.recording(name),
                      FileManager.default.fileExists(atPath: url.path) else { return nil }
                return (play.elapsed(before: index), scene.seconds, url)
            }
            guard !voices.isEmpty else {
                try FileManager.default.moveItem(at: silent, to: output)
                return Result(url: output, hasDialogue: false)
            }
            try await addVoices(voices, video: silent, destination: output)
            try? FileManager.default.removeItem(at: silent)
            return Result(url: output, hasDialogue: true)
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    private static func writeVideo(_ play: Play, to url: URL, progress: (Double) -> Void) async throws {
        let size = StageArt.size
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: Int(size.width), AVVideoHeightKey: Int(size.height),
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2
            ],
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 3_000_000, AVVideoExpectedSourceFrameRateKey: 24]
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        let buffers = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Int(size.width), kCVPixelBufferHeightKey as String: Int(size.height)
        ])
        guard writer.canAdd(input) else { throw Failure.video }
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? Failure.video }
        var completed = false
        defer { if !completed { writer.cancelWriting() } }
        writer.startSession(atSourceTime: .zero)
        let frames = play.duration * 24
        let colorProperties = [
            kCVImageBufferColorPrimariesKey: kCVImageBufferColorPrimaries_ITU_R_709_2,
            kCVImageBufferTransferFunctionKey: kCVImageBufferTransferFunction_ITU_R_709_2,
            kCVImageBufferYCbCrMatrixKey: kCVImageBufferYCbCrMatrix_ITU_R_709_2
        ] as CFDictionary
        // Render into the same profile Core Video uses when reading the encoded frames.
        guard let color = CVImageBufferCreateColorSpaceFromAttachments(colorProperties)?.takeRetainedValue()
        else { throw Failure.video }
        for index in 0..<frames {
            try Task.checkCancellation()
            while !input.isReadyForMoreMediaData {
                guard writer.status == .writing else { throw writer.error ?? Failure.video }
                try await Task.sleep(for: .milliseconds(5))
            }
            let appended = autoreleasepool {
                guard let pool = buffers.pixelBufferPool else { return false }
                var buffer: CVPixelBuffer?
                guard CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &buffer) == kCVReturnSuccess,
                      let buffer else { return false }
                let image = StageArt.frame(play: play, time: Double(index) / 24)
                guard let cgImage = image.cgImage else { return false }
                CVBufferSetAttachments(buffer, colorProperties, .shouldPropagate)
                CVPixelBufferLockBaseAddress(buffer, [])
                let context = CGContext(data: CVPixelBufferGetBaseAddress(buffer), width: Int(size.width),
                                        height: Int(size.height), bitsPerComponent: 8,
                                        bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: color,
                                        bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue |
                                            CGImageAlphaInfo.noneSkipFirst.rawValue)
                context?.draw(cgImage, in: CGRect(origin: .zero, size: size))
                CVPixelBufferUnlockBaseAddress(buffer, [])
                guard context != nil else { return false }
                return buffers.append(buffer, withPresentationTime: CMTime(value: Int64(index), timescale: 24))
            }
            guard appended else { throw writer.error ?? Failure.video }
            if index.isMultiple(of: 8) {
                progress(Double(index) / Double(frames))
                await Task.yield()
            }
        }
        writer.endSession(atSourceTime: CMTime(value: Int64(frames), timescale: 24))
        input.markAsFinished()
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? Failure.video }
        completed = true
        progress(1)
    }

    private static func addVoices(_ voices: [(Int, Int, URL)], video: URL, destination: URL) async throws {
        let composition = AVMutableComposition()
        let asset = AVURLAsset(url: video)
        let duration = try await asset.load(.duration)
        guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first,
              let picture = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
              let sound = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
        else { throw Failure.audio }
        try picture.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: videoTrack, at: .zero)
        var end = CMTime.zero
        for (start, length, url) in voices {
            let voice = AVURLAsset(url: url)
            guard let track = try await voice.loadTracks(withMediaType: .audio).first else { throw Failure.audio }
            let available = try await track.load(.timeRange)
            let clip = min(available.duration, CMTime(seconds: Double(length), preferredTimescale: 600))
            guard clip > .zero else { throw Failure.audio }
            let position = CMTime(seconds: Double(start), preferredTimescale: 600)
            if position > end { sound.insertEmptyTimeRange(CMTimeRange(start: end, end: position)) }
            try sound.insertTimeRange(CMTimeRange(start: available.start, duration: clip), of: track, at: position)
            end = position + clip
        }
        guard let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough)
        else { throw Failure.audio }
        if #available(iOS 18, *) {
            try await session.export(to: destination, as: .mp4)
        } else {
            session.outputURL = destination
            session.outputFileType = .mp4
            await session.export()
            guard session.status == .completed else { throw session.error ?? Failure.audio }
        }
    }
}

@MainActor
final class Voice: NSObject, ObservableObject, AVAudioRecorderDelegate {
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var finished: ((String?) -> Void)?
    @Published private(set) var isRecording = false
    static var silentQA: Bool {
        #if DEBUG && targetEnvironment(simulator)
        if AppStoreShots.screen != nil { return true }
        #endif
        return ProcessInfo.processInfo.arguments.contains("-TigRapawSilentQA")
    }

    func record(seconds: Int, finished: @escaping (String?) -> Void) throws {
        stopPlayback()
        let name = UUID().uuidString + ".m4a"
        let url = try StudioFiles.recording(name)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .default)
        try session.setActive(true)
        do {
            let recorder = try AVAudioRecorder(url: url, settings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1, AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ])
            recorder.delegate = self
            guard recorder.record(forDuration: Double(seconds)) else { throw CocoaError(.fileWriteUnknown) }
            self.recorder = recorder
            self.finished = finished
            isRecording = true
        } catch {
            try? FileManager.default.removeItem(at: url)
            try? session.setActive(false)
            throw error
        }
    }

    func stopRecording() { recorder?.stop() }

    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        let url = recorder.url
        Task { @MainActor in completeRecording(url, succeeded: flag) }
    }

    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: (any Error)?) {
        let url = recorder.url
        Task { @MainActor in completeRecording(url, succeeded: false) }
    }

    private func completeRecording(_ url: URL, succeeded: Bool) {
        guard recorder?.url == url else { return }
        recorder = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false)
        if !succeeded { try? FileManager.default.removeItem(at: url) }
        let callback = finished
        finished = nil
        callback?(succeeded ? url.lastPathComponent : nil)
    }

    func play(_ name: String?, offset: Double) {
        stopPlayback()
        guard !Self.silentQA, let name, let url = try? StudioFiles.recording(name),
              let player = try? AVAudioPlayer(contentsOf: url), offset < player.duration else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default)
        try? session.setActive(true)
        player.currentTime = offset
        player.play()
        self.player = player
    }

    func stopPlayback() {
        guard let player else { return }
        player.stop()
        self.player = nil
        try? AVAudioSession.sharedInstance().setActive(false)
    }
}

@MainActor
enum TheatreSound {
    enum Cue: String, CaseIterable {
        case puppet, lamp, curtain
    }

    private static var player: AVAudioPlayer?

    static func resource(for cue: Cue) -> URL? {
        Bundle.main.url(forResource: cue.rawValue, withExtension: "wav", subdirectory: "Audio")
    }

    static func play(_ cue: Cue) {
        guard !Voice.silentQA, let url = resource(for: cue),
              let next = try? AVAudioPlayer(contentsOf: url) else { return }
        let session = AVAudioSession.sharedInstance()
        if session.category != .ambient {
            try? session.setCategory(.ambient, mode: .default)
        }
        try? session.setActive(true)
        player?.stop()
        player = next
        next.play()
    }
}
