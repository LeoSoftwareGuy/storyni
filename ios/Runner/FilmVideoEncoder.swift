import AVFoundation
import Accelerate
import Flutter
import Photos
import UIKit

/// The film's video encoder (#617): writes an H.264 MP4 from the raw RGBA
/// frames the Dart export paints, one frame per message, with
/// AVAssetWriter. Frames are timed `index / fps`. With a track, the film's
/// music is mixed in as AAC in the same pass ([FilmAudioMix]).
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
  private var audio: FilmAudioMix?

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "start": start(args, result: result)
    case "finish": finish(result: result)
    case "cancel": cancel(result: result)
    case "deviceState": result(Self.deviceState())
    case "saveToPhotos": saveToPhotos(args["path"] as? String, result: result)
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
      self.audio?.cancel()
      self.writer?.cancelWriting()
      let url = URL(fileURLWithPath: path)
      try? FileManager.default.removeItem(at: url)
      do {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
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
        var audio: FilmAudioMix?
        if let asset = args["audioAsset"] as? String {
          guard let key = self.registrar?.lookupKey(forAsset: asset),
            let trackPath = Bundle.main.path(forResource: key, ofType: nil)
          else {
            throw NSError(domain: "FilmVideoEncoder", code: 3, userInfo: [NSLocalizedDescriptionKey: "No bundled track \(asset)"])
          }
          let mix = try FilmAudioMix(
            trackPath: trackPath,
            length: (args["length"] as? Double) ?? 0,
            speed: (args["audioSpeed"] as? Double) ?? 1,
            fadeIn: (args["fadeIn"] as? Double) ?? 0,
            fadeOut: (args["fadeOut"] as? Double) ?? 0,
            bitrate: (args["audioBitrate"] as? Int) ?? 128_000)
          guard writer.canAdd(mix.input) else {
            throw NSError(domain: "FilmVideoEncoder", code: 4, userInfo: [NSLocalizedDescriptionKey: "Can't add the audio input"])
          }
          writer.add(mix.input)
          audio = mix
        }
        guard writer.startWriting() else {
          throw writer.error ?? NSError(domain: "FilmVideoEncoder", code: 2, userInfo: nil)
        }
        writer.startSession(atSourceTime: .zero)
        try audio?.start()
        self.audio = audio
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
        Self.onMain {
          result(FlutterError(code: "start_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private func append(_ data: Data?, reply: @escaping FlutterReply) {
    queue.async {
      let error: Data? = self.appendFrame(data).flatMap { $0.data(using: .utf8) }
      Self.onMain { reply(error) }
    }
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
    var waited = 0
    while !input.isReadyForMoreMediaData {
      // The writer interleaves in chunks (about 1 s): it may want more
      // music before it takes more picture. Its readiness paces the music.
      audio?.pump()
      if writer.status != .writing {
        return "Writer stopped at frame \(frameIndex): \(writer.error?.localizedDescription ?? "status \(writer.status.rawValue)")"
      }
      if waited > 5000 {
        return "Encoder not ready after 5 s at frame \(frameIndex); music: \(audio?.state ?? "none")"
      }
      usleep(1000)
      waited += 1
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
    audio?.pump()
    return nil
  }

  private func finish(result: @escaping FlutterResult) {
    queue.async {
      guard let writer = self.writer, let input = self.input, let url = self.url else {
        Self.onMain { result(FlutterError(code: "not_started", message: "No export started", details: nil)) }
        return
      }
      input.markAsFinished()
      if let audio = self.audio, !audio.drain() {
        writer.cancelWriting()
        self.reset()
        Self.onMain {
          UIApplication.shared.isIdleTimerDisabled = false
          result(FlutterError(code: "finish_failed", message: "The music didn't finish writing", details: nil))
        }
        return
      }
      let done = DispatchSemaphore(value: 0)
      writer.finishWriting { done.signal() }
      done.wait()
      self.reset()
      let error = writer.status == .completed ? nil : writer.error
      let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
      Self.onMain {
        UIApplication.shared.isIdleTimerDisabled = false
        if let error = error {
          result(FlutterError(code: "finish_failed", message: error.localizedDescription, details: nil))
        } else {
          result(size)
        }
      }
    }
  }

  private func cancel(result: @escaping FlutterResult) {
    queue.async {
      self.audio?.cancel()
      self.writer?.cancelWriting()
      if let url = self.url { try? FileManager.default.removeItem(at: url) }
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
    audio = nil
    frameIndex = 0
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

  private static func deviceState() -> [String: Any] {
    return [
      "thermal": ProcessInfo.processInfo.thermalState.rawValue,
      "lowPower": ProcessInfo.processInfo.isLowPowerModeEnabled,
      "memoryMb": memoryFootprintMb(),
      "model": hardwareModel(),
    ]
  }

  private static func memoryFootprintMb() -> Double {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(
      MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    let status = withUnsafeMutablePointer(to: &info) {
      $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
        task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
      }
    }
    return status == KERN_SUCCESS ? Double(info.phys_footprint) / 1e6 : 0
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
/// `fadeOut` s. Read as PCM through an audio mix and encoded as AAC by the
/// video's writer, interleaved with the frames ([pump]).
private final class FilmAudioMix {
  let input: AVAssetWriterInput
  private let reader: AVAssetReader
  private let output: AVAssetReaderAudioMixOutput
  private var pending: CMSampleBuffer?
  private(set) var done = false
  private var appended = CMTime.zero
  private var failure: String?

  /// Where the music is, for an error message.
  var state: String {
    let next = pending.map { String(format: "%.2f", CMSampleBufferGetPresentationTimeStamp($0).seconds) } ?? "-"
    return String(
      format: "written to %.2f s, next %@, ready %@, done %@, reader %d%@",
      appended.seconds, next, input.isReadyForMoreMediaData ? "yes" : "no",
      done ? "yes" : "no", reader.status.rawValue, failure.map { ", \($0)" } ?? "")
  }

  init(
    trackPath: String, length: Double, speed: Double, fadeIn: Double,
    fadeOut: Double, bitrate: Int
  ) throws {
    let asset = AVURLAsset(url: URL(fileURLWithPath: trackPath))
    let (tracks, duration) = try Self.blocking {
      (try await asset.loadTracks(withMediaType: .audio), try await asset.load(.duration))
    }
    guard let source = tracks.first, length > 0 else {
      throw NSError(domain: "FilmAudioMix", code: 1, userInfo: [NSLocalizedDescriptionKey: "The track has no audio"])
    }
    let composition = AVMutableComposition()
    guard
      let track = composition.addMutableTrack(
        withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    else {
      throw NSError(domain: "FilmAudioMix", code: 2, userInfo: [NSLocalizedDescriptionKey: "No composition track"])
    }
    let whole = CMTimeRange(start: .zero, duration: duration)
    try track.insertTimeRange(whole, of: source, at: .zero)
    if speed > 0 && speed != 1 {
      track.scaleTimeRange(whole, toDuration: CMTimeMultiplyByFloat64(duration, multiplier: 1 / speed))
    }

    func at(_ seconds: Double) -> CMTime { CMTime(seconds: seconds, preferredTimescale: 44_100) }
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

    reader = try AVAssetReader(asset: composition)
    reader.timeRange = CMTimeRange(start: .zero, end: end)
    output = AVAssetReaderAudioMixOutput(
      audioTracks: [track],
      audioSettings: [
        AVFormatIDKey: kAudioFormatLinearPCM,
        AVSampleRateKey: 44_100,
        AVNumberOfChannelsKey: 2,
        AVLinearPCMBitDepthKey: 16,
        AVLinearPCMIsFloatKey: false,
        AVLinearPCMIsBigEndianKey: false,
        AVLinearPCMIsNonInterleaved: false,
      ])
    output.audioMix = mix
    output.audioTimePitchAlgorithm = .spectral
    guard reader.canAdd(output) else {
      throw NSError(domain: "FilmAudioMix", code: 3, userInfo: [NSLocalizedDescriptionKey: "Can't read the track"])
    }
    reader.add(output)

    input = AVAssetWriterInput(
      mediaType: .audio,
      outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: 44_100,
        AVNumberOfChannelsKey: 2,
        AVEncoderBitRateKey: bitrate,
      ])
    input.expectsMediaDataInRealTime = false
  }

  /// Starts reading; after the writer started writing.
  func start() throws {
    guard reader.startReading() else {
      throw reader.error ?? NSError(domain: "FilmAudioMix", code: 4, userInfo: nil)
    }
  }

  /// Appends music while the writer takes it. The writer's readiness keeps
  /// it from running far ahead of the picture (it interleaves the two), so
  /// nothing here may hold music back: the writer can wait for music
  /// before it takes the next frame.
  func pump() {
    while !done && input.isReadyForMoreMediaData {
      if pending == nil {
        guard let next = output.copyNextSampleBuffer() else {
          if reader.status == .failed {
            failure = reader.error?.localizedDescription ?? "reader failed"
          }
          input.markAsFinished()
          done = true
          return
        }
        pending = next
      }
      guard let buffer = pending else { return }
      pending = nil
      appended = CMSampleBufferGetPresentationTimeStamp(buffer)
      if !input.append(buffer) {
        failure = "append failed"
        // The writer failed; finishing reports why.
        done = true
        return
      }
    }
  }

  /// Writes the rest of the music, once the picture is all in. False if
  /// the writer stopped taking it.
  func drain() -> Bool {
    var waited = 0
    while !done {
      pump()
      if done { break }
      if waited > 5000 { return false }
      usleep(1000)
      waited += 1
    }
    return true
  }

  func cancel() {
    reader.cancelReading()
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
