import AVFoundation
import Accelerate
import Flutter
import Photos
import UIKit

/// The film's video encoder (#617): writes an H.264 MP4 from the raw RGBA
/// frames the Dart export paints, one frame per message, with
/// AVAssetWriter. Frames are timed `index / fps`. With a track, the film's
/// music is rendered first to its own AAC file ([FilmMusicRender]) and
/// joined to the finished video by copying both streams into the MP4
/// (no re-encode). One writer fed music and picture together stalled:
/// it interleaves the two and waited for one while refusing the other.
///
/// `storyni/film_export` (methods): start, finish, cancel, deviceState,
/// saveToPhotos. `storyni/film_export/frames` (binary): one frame per
/// message; the reply is empty once the frame is appended, or an error
/// message in UTF-8.
final class FilmVideoEncoder: NSObject {
  private static var shared: FilmVideoEncoder?

  static func register(with registrar: FlutterPluginRegistrar) {
    let encoder = FilmVideoEncoder()
    let messenger = registrar.messenger()
    let control = FlutterMethodChannel(
      name: "storyni/film_export", binaryMessenger: messenger)
    control.setMethodCallHandler { call, result in
      encoder.handle(call, result: result)
    }
    let frames = FlutterBasicMessageChannel(
      name: "storyni/film_export/frames", binaryMessenger: messenger,
      codec: FlutterBinaryCodec.sharedInstance())
    frames.setMessageHandler { message, reply in
      encoder.append(message as? Data, reply: reply)
    }
    encoder.registrar = registrar
    encoder.channels = [control, frames]
    shared = encoder
  }

  private var channels: [NSObject] = []
  private var registrar: FlutterPluginRegistrar?
  private let queue = DispatchQueue(label: "storyni.film-export", qos: .userInitiated)

  // Touched on `queue` only.
  private var writer: AVAssetWriter?
  private var input: AVAssetWriterInput?
  private var adaptor: AVAssetWriterInputPixelBufferAdaptor?
  private var url: URL?
  private var width = 0
  private var height = 0
  private var fps: Int32 = 30
  private var frameIndex: Int64 = 0
  /// The video alone while it's written, and the rendered music; null
  /// without a track (the video is written straight to `url`).
  private var videoURL: URL?
  private var musicURL: URL?

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "start": start(args, result: result)
    case "finish": finish(result: result)
    case "cancel": cancel(result: result)
    case "deviceState": result(Self.deviceState())
    case "saveToPhotos": saveToPhotos(args["path"] as? String, result: result)
    case "photoAccess": photoAccess(request: args["request"] as? Bool ?? false, result: result)
    case "openSettings": openSettings(result: result)
    case "share": share(args["path"] as? String, result: result)
    case "freeSpace": result(Self.freeSpace())
    default: result(FlutterMethodNotImplemented)
    }
  }

  private static func onMain(_ work: @escaping () -> Void) {
    DispatchQueue.main.async(execute: work)
  }

  private func start(_ args: [String: Any], result: @escaping FlutterResult) {
    guard let path = args["path"] as? String,
      let width = args["width"] as? Int, let height = args["height"] as? Int,
      let fps = args["fps"] as? Int, let bitrate = args["bitrate"] as? Int
    else {
      result(FlutterError(code: "bad_args", message: "start needs path, size, fps, bitrate", details: nil))
      return
    }
    queue.async {
      self.writer?.cancelWriting()
      self.removeTemporaryFiles()
      let url = URL(fileURLWithPath: path)
      try? FileManager.default.removeItem(at: url)
      do {
        var musicURL: URL?
        if let asset = args["audioAsset"] as? String {
          guard let key = self.registrar?.lookupKey(forAsset: asset),
            let trackPath = Bundle.main.path(forResource: key, ofType: nil)
          else {
            throw NSError(domain: "FilmVideoEncoder", code: 3, userInfo: [NSLocalizedDescriptionKey: "No bundled track \(asset)"])
          }
          let music = URL(fileURLWithPath: path + ".music.m4a")
          try? FileManager.default.removeItem(at: music)
          EncoderWait.longest = 0
          try FilmMusicRender.render(
            trackPath: trackPath,
            to: music,
            length: (args["length"] as? Double) ?? 0,
            speed: (args["audioSpeed"] as? Double) ?? 1,
            fadeIn: (args["fadeIn"] as? Double) ?? 0,
            fadeOut: (args["fadeOut"] as? Double) ?? 0,
            bitrate: (args["audioBitrate"] as? Int) ?? 128_000)
          musicURL = music
        }
        let videoURL = musicURL == nil ? url : URL(fileURLWithPath: path + ".video.mp4")
        try? FileManager.default.removeItem(at: videoURL)
        let writer = try AVAssetWriter(outputURL: videoURL, fileType: .mp4)
        let settings: [String: Any] = [
          AVVideoCodecKey: AVVideoCodecType.h264,
          AVVideoWidthKey: width,
          AVVideoHeightKey: height,
          AVVideoCompressionPropertiesKey: [
            AVVideoAverageBitRateKey: bitrate,
            AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            AVVideoExpectedSourceFrameRateKey: fps,
            AVVideoMaxKeyFrameIntervalKey: fps * 2,
          ],
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
          assetWriterInput: input,
          sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
            kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
          ])
        guard writer.canAdd(input) else {
          throw NSError(domain: "FilmVideoEncoder", code: 1, userInfo: [NSLocalizedDescriptionKey: "Can't add the video input"])
        }
        writer.add(input)
        guard writer.startWriting() else {
          throw writer.error ?? NSError(domain: "FilmVideoEncoder", code: 2, userInfo: nil)
        }
        writer.startSession(atSourceTime: .zero)
        EncoderWait.longest = 0
        self.videoURL = musicURL == nil ? nil : videoURL
        self.musicURL = musicURL
        self.writer = writer
        self.input = input
        self.adaptor = adaptor
        self.url = url
        self.width = width
        self.height = height
        self.fps = Int32(fps)
        self.frameIndex = 0
        Self.onMain {
          // The phone mustn't lock mid-export: the film can't render then.
          UIApplication.shared.isIdleTimerDisabled = true
          result(nil)
        }
      } catch {
        self.writer?.cancelWriting()
        try? FileManager.default.removeItem(at: url)
        for temp in [path + ".music.m4a", path + ".video.mp4"] {
          try? FileManager.default.removeItem(atPath: temp)
        }
        self.reset()
        let stall = error as? ExportStall
        Self.onMain {
          result(
            FlutterError(
              code: stall == nil ? "start_failed" : "stalled",
              message: error.localizedDescription, details: stall?.step))
        }
      }
    }
  }

  private func append(_ data: Data?, reply: @escaping FlutterReply) {
    queue.async {
      guard let message = self.appendFrame(data) else {
        Self.onMain { reply(nil) }
        return
      }
      // A failed frame ends the export: nothing half-written is kept.
      self.abort()
      Self.onMain {
        UIApplication.shared.isIdleTimerDisabled = false
        reply(message.data(using: .utf8))
      }
    }
  }

  /// Cancels the export in progress and deletes its files.
  private func abort() {
    writer?.cancelWriting()
    if let url = url { try? FileManager.default.removeItem(at: url) }
    removeTemporaryFiles()
    reset()
  }

  /// Appends one frame; an error message, or nil.
  private func appendFrame(_ data: Data?) -> String? {
    guard let writer = writer, let input = input, let adaptor = adaptor else {
      return "No export started"
    }
    guard writer.status == .writing else {
      return "Writer stopped: \(writer.error?.localizedDescription ?? "\(writer.status.rawValue)")"
    }
    guard let data = data, data.count == width * height * 4 else {
      return "Frame is \(data?.count ?? 0) bytes, expected \(width * height * 4)"
    }
    let time = CMTime(value: frameIndex, timescale: fps)
    switch EncoderWait.until({ input.isReadyForMoreMediaData }, stopped: { writer.status != .writing }) {
    case .ready: break
    case .stopped:
      return "Writer stopped at frame \(frameIndex): \(writer.error?.localizedDescription ?? "status \(writer.status.rawValue)")"
    case .timedOut:
      return ExportStall(
        step: "video encoder",
        detail: "took no frame for \(Int(EncoderWait.limit)) s at frame \(frameIndex)"
      ).frameReply
    }
    guard let pool = adaptor.pixelBufferPool else { return "No pixel buffer pool" }
    var buffer: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
    guard let pixels = buffer else { return "No pixel buffer" }
    CVPixelBufferLockBaseAddress(pixels, [])
    defer { CVPixelBufferUnlockBaseAddress(pixels, []) }
    let permuted: vImage_Error = data.withUnsafeBytes { raw in
      var src = vImage_Buffer(
        data: UnsafeMutableRawPointer(mutating: raw.baseAddress!),
        height: vImagePixelCount(height), width: vImagePixelCount(width),
        rowBytes: width * 4)
      var dst = vImage_Buffer(
        data: CVPixelBufferGetBaseAddress(pixels),
        height: vImagePixelCount(height), width: vImagePixelCount(width),
        rowBytes: CVPixelBufferGetBytesPerRow(pixels))
      // RGBA → BGRA.
      let map: [UInt8] = [2, 1, 0, 3]
      return vImagePermuteChannels_ARGB8888(&src, &dst, map, vImage_Flags(kvImageNoFlags))
    }
    guard permuted == kvImageNoError else { return "vImage error \(permuted)" }
    guard adaptor.append(pixels, withPresentationTime: time) else {
      return "Append failed: \(writer.error?.localizedDescription ?? "unknown")"
    }
    frameIndex += 1
    return nil
  }

  private func finish(result: @escaping FlutterResult) {
    queue.async {
      guard let writer = self.writer, let input = self.input, let url = self.url else {
        Self.onMain { result(FlutterError(code: "not_started", message: "No export started", details: nil)) }
        return
      }
      input.markAsFinished()
      let done = DispatchSemaphore(value: 0)
      writer.finishWriting { done.signal() }
      var error: Error?
      if done.wait(timeout: .now() + EncoderWait.limit) == .timedOut {
        writer.cancelWriting()
        error = ExportStall(step: "video writer", detail: "didn't finish the file in \(Int(EncoderWait.limit)) s")
      } else if writer.status != .completed {
        error = writer.error ?? NSError(domain: "FilmVideoEncoder", code: 5, userInfo: [NSLocalizedDescriptionKey: "The video didn't finish"])
      }
      if error == nil, let video = self.videoURL, let music = self.musicURL {
        do {
          try FilmMusicRender.join(video: video, music: music, to: url)
        } catch let joinError {
          error = joinError
        }
      }
      self.removeTemporaryFiles()
      self.reset()
      if error != nil { try? FileManager.default.removeItem(at: url) }
      let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
      let stall = error as? ExportStall
      Self.onMain {
        UIApplication.shared.isIdleTimerDisabled = false
        if let error = error {
          result(
            FlutterError(
              code: stall == nil ? "finish_failed" : "stalled",
              message: error.localizedDescription, details: stall?.step))
        } else {
          result(size)
        }
      }
    }
  }

  private func cancel(result: @escaping FlutterResult) {
    queue.async {
      self.writer?.cancelWriting()
      if let url = self.url { try? FileManager.default.removeItem(at: url) }
      self.removeTemporaryFiles()
      self.reset()
      Self.onMain {
        UIApplication.shared.isIdleTimerDisabled = false
        result(nil)
      }
    }
  }

  private func reset() {
    writer = nil
    input = nil
    adaptor = nil
    url = nil
    videoURL = nil
    musicURL = nil
    frameIndex = 0
  }

  private func removeTemporaryFiles() {
    for temp in [videoURL, musicURL].compactMap({ $0 }) {
      try? FileManager.default.removeItem(at: temp)
    }
  }

  private func saveToPhotos(_ path: String?, result: @escaping FlutterResult) {
    guard let path = path else {
      result(false)
      return
    }
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      guard status == .authorized || status == .limited else {
        Self.onMain { result(false) }
        return
      }
      PHPhotoLibrary.shared().performChanges({
        PHAssetCreationRequest.creationRequestForAssetFromVideo(
          atFileURL: URL(fileURLWithPath: path))
      }) { ok, _ in
        Self.onMain { result(ok) }
      }
    }
  }

  /// Save video's add-only Photos access (#617): "granted" (limited
  /// counts: adding works), "denied" (denied or restricted) or
  /// "undetermined". With [request], an undetermined access asks first.
  private func photoAccess(request: Bool, result: @escaping FlutterResult) {
    func answer(_ status: PHAuthorizationStatus) -> String {
      switch status {
      case .authorized, .limited: return "granted"
      case .notDetermined: return "undetermined"
      default: return "denied"
      }
    }
    let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
    guard request, status == .notDetermined else {
      result(answer(status))
      return
    }
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { granted in
      Self.onMain { result(answer(granted)) }
    }
  }

  /// The system share sheet with the saved video (#617 PR 4). Answers
  /// once the sheet is gone: true when the user sent it somewhere. On
  /// iPad it points at the bottom middle of the screen, where Share is.
  private func share(_ path: String?, result: @escaping FlutterResult) {
    guard let path, FileManager.default.fileExists(atPath: path),
      let presenter = Self.topViewController()
    else {
      result(false)
      return
    }
    let sheet = UIActivityViewController(
      activityItems: [URL(fileURLWithPath: path)],
      applicationActivities: nil
    )
    sheet.completionWithItemsHandler = { _, completed, _, _ in
      Self.onMain { result(completed) }
    }
    if let popover = sheet.popoverPresentationController {
      let view = presenter.view!
      popover.sourceView = view
      popover.sourceRect = CGRect(
        x: view.bounds.midX, y: view.bounds.maxY - 80, width: 1, height: 1)
      popover.permittedArrowDirections = [.down]
    }
    presenter.present(sheet, animated: true)
  }

  /// The view controller on top: the share sheet goes over it.
  private static func topViewController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    var top = window?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }

  /// Opens the app's page in Settings (Photos access).
  private func openSettings(result: @escaping FlutterResult) {
    guard let url = URL(string: UIApplication.openSettingsURLString) else {
      result(false)
      return
    }
    UIApplication.shared.open(url) { ok in result(ok) }
  }

  /// Free space for a file the user asked for, bytes: iOS counts what it
  /// can purge (caches) as free for "important" use.
  private static func freeSpace() -> Int {
    let home = URL(fileURLWithPath: NSHomeDirectory())
    let values = try? home.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
    return Int(values?.volumeAvailableCapacityForImportantUsage ?? 0)
  }

  private static func deviceState() -> [String: Any] {
    return [
      "thermal": ProcessInfo.processInfo.thermalState.rawValue,
      "lowPower": ProcessInfo.processInfo.isLowPowerModeEnabled,
      "memoryMb": memoryFootprintMb(),
      "graphicsMb": vmInfo().map { Double($0.ledger_tag_graphics_footprint) / 1e6 } ?? 0,
      "mallocMb": vmInfo().map { Double($0.internal) / 1e6 } ?? 0,
      "physicalBytes": Int(ProcessInfo.processInfo.physicalMemory),
      "model": hardwareModel(),
      "appVersion": appVersion(),
      "longestWaitMs": Int(EncoderWait.longest * 1000),
    ]
  }

  private static func memoryFootprintMb() -> Double {
    vmInfo().map { Double($0.phys_footprint) / 1e6 } ?? 0
  }

  /// The task's memory counters (#634: footprint, and its GPU part).
  private static func vmInfo() -> task_vm_info_data_t? {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(
      MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    let status = withUnsafeMutablePointer(to: &info) {
      $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
        task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
      }
    }
    return status == KERN_SUCCESS ? info : nil
  }

  /// "1.0.0 (12)": the version and build (#632).
  private static func appVersion() -> String {
    let info = Bundle.main.infoDictionary
    let version = info?["CFBundleShortVersionString"] as? String ?? "?"
    let build = info?["CFBundleVersion"] as? String ?? "?"
    return "\(version) (\(build))"
  }

  private static func hardwareModel() -> String {
    var system = utsname()
    uname(&system)
    return withUnsafeBytes(of: &system.machine) { raw in
      String(decoding: raw.prefix(while: { $0 != 0 }), as: UTF8.self)
    }
  }
}

/// A film's music for its MP4 (#617), as `FilmMusic` plays it: the bundled
/// track from film time 0 to the film's length, `speed` times as fast with
/// its pitch kept, fading in over `fadeIn` s and out over the last
/// `fadeOut` s. [render] writes it to its own AAC file before the frames;
/// [join] puts it beside the finished video, copying both streams.
enum FilmMusicRender {
  static func render(
    trackPath: String, to url: URL, length: Double, speed: Double,
    fadeIn: Double, fadeOut: Double, bitrate: Int
  ) throws {
    let asset = AVURLAsset(url: URL(fileURLWithPath: trackPath))
    let (tracks, duration) = try blocking {
      (try await asset.loadTracks(withMediaType: .audio), try await asset.load(.duration))
    }
    guard let source = tracks.first, length > 0 else {
      throw failure(1, "The track has no audio")
    }
    // The track's own rate (44.1 or 48 kHz): resampling in the mix's
    // offline mixer stalled the 48 kHz tracks in the Simulator.
    let formats = try blocking { try await source.load(.formatDescriptions) }
    let rate = formats.first
      .flatMap { CMAudioFormatDescriptionGetStreamBasicDescription($0)?.pointee.mSampleRate }
      .flatMap { $0 > 0 ? $0 : nil } ?? 44_100
    let composition = AVMutableComposition()
    guard
      let track = composition.addMutableTrack(
        withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw failure(2, "No composition track") }
    let whole = CMTimeRange(start: .zero, duration: duration)
    try track.insertTimeRange(whole, of: source, at: .zero)
    if speed > 0 && speed != 1 {
      track.scaleTimeRange(whole, toDuration: CMTimeMultiplyByFloat64(duration, multiplier: 1 / speed))
    }

    func at(_ seconds: Double) -> CMTime { CMTime(seconds: seconds, preferredTimescale: CMTimeScale(rate)) }
    let end = at(length)
    let fadeInEnd = min(fadeIn, length / 2)
    let fadeOutStart = max(fadeInEnd, length - fadeOut)
    let volume = AVMutableAudioMixInputParameters(track: track)
    if fadeInEnd > 0 {
      volume.setVolumeRamp(
        fromStartVolume: 0, toEndVolume: 1,
        timeRange: CMTimeRange(start: .zero, end: at(fadeInEnd)))
    }
    volume.setVolumeRamp(
      fromStartVolume: 1, toEndVolume: 0,
      timeRange: CMTimeRange(start: at(fadeOutStart), end: end))
    let mix = AVMutableAudioMix()
    mix.inputParameters = [volume]

    let reader = try AVAssetReader(asset: composition)
    reader.timeRange = CMTimeRange(start: .zero, end: end)
    let output = AVAssetReaderAudioMixOutput(
      audioTracks: [track],
      audioSettings: [
        AVFormatIDKey: kAudioFormatLinearPCM,
        AVSampleRateKey: rate,
        AVNumberOfChannelsKey: 2,
        AVLinearPCMBitDepthKey: 16,
        AVLinearPCMIsFloatKey: false,
        AVLinearPCMIsBigEndianKey: false,
        AVLinearPCMIsNonInterleaved: false,
      ])
    output.audioMix = mix
    output.audioTimePitchAlgorithm = .spectral
    guard reader.canAdd(output) else { throw failure(3, "Can't read the track") }
    reader.add(output)

    let writer = try AVAssetWriter(outputURL: url, fileType: .m4a)
    let input = AVAssetWriterInput(
      mediaType: .audio,
      outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: rate,
        AVNumberOfChannelsKey: 2,
        AVEncoderBitRateKey: bitrate,
      ])
    input.expectsMediaDataInRealTime = false
    guard writer.canAdd(input) else { throw failure(4, "Can't write the music") }
    writer.add(input)
    guard reader.startReading() else { throw reader.error ?? failure(5, "Can't read the track") }
    guard writer.startWriting() else { throw writer.error ?? failure(6, "Can't write the music") }
    writer.startSession(atSourceTime: .zero)

    // The reader can block inside copyNextSampleBuffer (its offline mixer
    // hung in the Simulator): a watchdog cancels it after a stretch with
    // no new sample, which makes the call return.
    let watchdog = StallWatchdog(limit: EncoderWait.limit) { reader.cancelReading() }
    defer { watchdog.stop() }
    // One input: nothing to interleave, so it only waits for the encoder.
    while let buffer = output.copyNextSampleBuffer() {
      watchdog.advance()
      let wait = EncoderWait.until({ input.isReadyForMoreMediaData }, stopped: { writer.status != .writing })
      if wait != .ready {
        reader.cancelReading()
        writer.cancelWriting()
        if wait == .timedOut {
          throw ExportStall(step: "music encoder", detail: "took no sample for \(Int(EncoderWait.limit)) s")
        }
        throw writer.error ?? failure(7, "The music encoder stopped")
      }
      watchdog.advance()
      guard input.append(buffer) else {
        reader.cancelReading()
        throw writer.error ?? failure(8, "The music encoder refused a sample")
      }
    }
    if watchdog.fired {
      writer.cancelWriting()
      throw ExportStall(step: "music reader", detail: "gave no sample for \(Int(EncoderWait.limit)) s")
    }
    if reader.status == .failed {
      writer.cancelWriting()
      throw reader.error ?? failure(9, "Reading the track failed")
    }
    input.markAsFinished()
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    done.wait()
    guard writer.status == .completed else {
      throw writer.error ?? failure(10, "The music didn't finish")
    }
  }

  /// The video and the music in one MP4 at [url], both streams copied as
  /// they are. The music is cut to the video's length.
  static func join(video: URL, music: URL, to url: URL) throws {
    let videoAsset = AVURLAsset(url: video)
    let musicAsset = AVURLAsset(url: music)
    let (videoTracks, musicTracks, length) = try blocking {
      (
        try await videoAsset.loadTracks(withMediaType: .video),
        try await musicAsset.loadTracks(withMediaType: .audio),
        try await videoAsset.load(.duration)
      )
    }
    guard let videoTrack = videoTracks.first, let musicTrack = musicTracks.first else {
      throw failure(11, "Nothing to join")
    }
    let musicLength = try blocking { try await musicAsset.load(.duration) }
    let composition = AVMutableComposition()
    guard
      let v = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
      let a = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw failure(12, "No composition tracks") }
    try v.insertTimeRange(CMTimeRange(start: .zero, duration: length), of: videoTrack, at: .zero)
    try a.insertTimeRange(
      CMTimeRange(start: .zero, duration: CMTimeMinimum(length, musicLength)), of: musicTrack, at: .zero)

    try? FileManager.default.removeItem(at: url)
    guard let export = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough)
    else { throw failure(13, "No export session") }
    export.outputURL = url
    export.outputFileType = .mp4
    let done = DispatchSemaphore(value: 0)
    export.exportAsynchronously { done.signal() }
    // Passthrough copies a minute of film in a second or two; the limit is
    // on a stretch with no progress, not on the whole join.
    var progress = export.progress
    var still = 0.0
    while done.wait(timeout: .now() + 1) == .timedOut {
      if export.progress > progress {
        progress = export.progress
        still = 0
      } else {
        still += 1
      }
      if still >= EncoderWait.limit {
        export.cancelExport()
        done.wait()
        throw ExportStall(step: "music join", detail: "made no progress for \(Int(EncoderWait.limit)) s")
      }
    }
    guard export.status == .completed else {
      throw export.error ?? failure(14, "Joining the music failed")
    }
  }

  private static func failure(_ code: Int, _ message: String) -> NSError {
    NSError(domain: "FilmMusicRender", code: code, userInfo: [NSLocalizedDescriptionKey: message])
  }

  /// Runs async AVFoundation loading from the encoder's serial queue.
  private static func blocking<T>(_ work: @escaping () async throws -> T) throws -> T {
    let done = DispatchSemaphore(value: 0)
    var outcome: Result<T, Error>?
    Task.detached {
      do { outcome = .success(try await work()) } catch { outcome = .failure(error) }
      done.signal()
    }
    done.wait()
    return try outcome!.get()
  }
}

/// Waiting for an AVAssetWriter input to take more (#617). Records the
/// longest wait of the export, for the Export test's report: a long wait
/// is the encoder falling behind, a timeout is the encoder stuck.
enum EncoderWait {
  enum Outcome { case ready, stopped, timedOut }

  /// How long the export may go with no progress, s: then it's stalled.
  static let limit = 30.0

  /// The longest wait since the export started, s.
  static var longest = 0.0

  static func until(_ ready: () -> Bool, stopped: () -> Bool) -> Outcome {
    if ready() { return .ready }
    let start = ProcessInfo.processInfo.systemUptime
    defer { longest = max(longest, ProcessInfo.processInfo.systemUptime - start) }
    while !ready() {
      if stopped() { return .stopped }
      if ProcessInfo.processInfo.systemUptime - start > limit { return .timedOut }
      usleep(1000)
    }
    return .ready
  }
}

/// An export step that stopped advancing (#617): the export is cancelled
/// and its files deleted. Dart reads `stalled` and the step.
struct ExportStall: LocalizedError {
  let step: String
  let detail: String

  init(step: String, detail: String) {
    self.step = step
    self.detail = detail
    NSLog("FilmVideoEncoder: export stalled at the %@: %@", step, detail)
  }

  var errorDescription: String? { "Stalled: the \(step) \(detail)" }

  /// A frame reply: `stalled|<step>|<message>`.
  var frameReply: String { "stalled|\(step)|\(errorDescription ?? detail)" }
}

/// Fires once when [advance] isn't called for [limit] seconds.
final class StallWatchdog {
  private let lock = NSLock()
  private var last = ProcessInfo.processInfo.systemUptime
  private var stopped = false
  private var didFire = false

  /// Whether it fired.
  var fired: Bool {
    lock.lock()
    defer { lock.unlock() }
    return didFire
  }

  init(limit: Double, onStall: @escaping () -> Void) {
    Thread.detachNewThread { [weak self] in
      while true {
        Thread.sleep(forTimeInterval: 0.5)
        guard let self = self else { return }
        self.lock.lock()
        let quiet = ProcessInfo.processInfo.systemUptime - self.last
        let done = self.stopped
        let fire = !done && quiet > limit
        if fire { self.didFire = true; self.stopped = true }
        self.lock.unlock()
        if done { return }
        if fire {
          onStall()
          return
        }
      }
    }
  }

  func advance() {
    lock.lock()
    last = ProcessInfo.processInfo.systemUptime
    lock.unlock()
  }

  func stop() {
    lock.lock()
    stopped = true
    lock.unlock()
  }
}
