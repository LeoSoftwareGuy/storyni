import AVFoundation
import Accelerate
import Flutter
import Photos
import UIKit

/// The film's video encoder (#617): writes an H.264 MP4 from the raw RGBA
/// frames the Dart export paints, one frame per message, with
/// AVAssetWriter. Frames are timed `index / fps`.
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
    encoder.channels = [control, frames]
    shared = encoder
  }

  private var channels: [NSObject] = []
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
        guard writer.startWriting() else {
          throw writer.error ?? NSError(domain: "FilmVideoEncoder", code: 2, userInfo: nil)
        }
        writer.startSession(atSourceTime: .zero)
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
    var waited = 0
    while !input.isReadyForMoreMediaData {
      if waited > 5000 { return "Encoder not ready after 5 s" }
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
    let time = CMTime(value: frameIndex, timescale: fps)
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
