// The films' export check (#617), part 2: looks at an exported MP4's
// pixels. For frames at 1 s, 3 s, the middle and the last second it measures,
// along each edge, the share of pixels that aren't black, so a film drawn
// into part of the frame (Sunkissed once filled the top left quarter) fails.
// Saves each frame as a PNG next to the video.
//
//   swift tool/film_export_check/check_frames.swift <video.mp4>...
//
// Exits 1 when any frame's edge is black.
import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A pixel counts as content when a channel is above this (0–255).
let floor: UInt8 = 12
/// An edge passes when at least this share of its band is content.
let minShare = 0.25
/// The band along each edge, px.
let band = 8

func frame(_ generator: AVAssetImageGenerator, at seconds: Double) throws -> CGImage {
  try generator.copyCGImage(at: CMTime(seconds: seconds, preferredTimescale: 600), actualTime: nil)
}

func rgba(_ image: CGImage) -> (bytes: [UInt8], width: Int, height: Int) {
  let w = image.width
  let h = image.height
  var bytes = [UInt8](repeating: 0, count: w * h * 4)
  let context = CGContext(
    data: &bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
  return (bytes, w, h)
}

/// The share of content pixels in each edge band: left, right, top, bottom.
func edgeShares(_ image: CGImage) -> [String: Double] {
  let (bytes, w, h) = rgba(image)
  func lit(_ x: Int, _ y: Int) -> Bool {
    let i = (y * w + x) * 4
    return bytes[i] > floor || bytes[i + 1] > floor || bytes[i + 2] > floor
  }
  func share(_ xs: Range<Int>, _ ys: Range<Int>) -> Double {
    var on = 0
    var all = 0
    for y in ys { for x in xs { all += 1; if lit(x, y) { on += 1 } } }
    return Double(on) / Double(max(all, 1))
  }
  return [
    "left": share(0..<band, 0..<h),
    "right": share((w - band)..<w, 0..<h),
    "top": share(0..<w, 0..<band),
    "bottom": share(0..<w, (h - band)..<h),
  ]
}

func savePNG(_ image: CGImage, _ url: URL) {
  guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
  else { return }
  CGImageDestinationAddImage(dest, image, nil)
  CGImageDestinationFinalize(dest)
}

func loadDuration(_ asset: AVURLAsset) -> Double {
  let done = DispatchSemaphore(value: 0)
  var seconds = 0.0
  Task.detached {
    seconds = (try? await asset.load(.duration).seconds) ?? 0
    done.signal()
  }
  done.wait()
  return seconds
}

var failed = false
for path in CommandLine.arguments.dropFirst() {
  let url = URL(fileURLWithPath: path)
  let asset = AVURLAsset(url: url)
  let generator = AVAssetImageGenerator(asset: asset)
  generator.requestedTimeToleranceBefore = .zero
  generator.requestedTimeToleranceAfter = .zero
  let duration = loadDuration(asset)
  let name = url.deletingPathExtension().lastPathComponent
  for (label, t) in [("1s", 1.0), ("3s", 3.0), ("middle", duration / 2), ("last", duration - 1)] {
    do {
      let image = try frame(generator, at: t)
      savePNG(image, url.deletingLastPathComponent().appendingPathComponent("\(name)_\(label).png"))
      let shares = edgeShares(image)
      let bad = shares.filter { $0.value < minShare }.keys.sorted()
      let summary = ["left", "right", "top", "bottom"]
        .map { String(format: "%@ %.0f%%", $0, shares[$0]! * 100) }.joined(separator: " · ")
      print("\(bad.isEmpty ? "PASS" : "FAIL") \(name) \(label) (\(String(format: "%.1f", t)) s, \(image.width)×\(image.height)): \(summary)")
      if !bad.isEmpty || image.width != 1080 || image.height != 1920 { failed = true }
    } catch {
      print("FAIL \(name) \(label): \(error.localizedDescription)")
      failed = true
    }
  }
}
exit(failed ? 1 : 0)
