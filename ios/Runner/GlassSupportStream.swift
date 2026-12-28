import Flutter
import UIKit

/// Tells the glass controls (#663) when not to blur: `storyni/glass_support`
/// sends `reduceTransparency` and `lowPower` once on listening and again
/// whenever either setting changes.
final class GlassSupportStream: NSObject, FlutterStreamHandler {
  private static var shared: GlassSupportStream?

  private var channel: FlutterEventChannel?
  private var sink: FlutterEventSink?

  static func register(with registrar: FlutterPluginRegistrar) {
    let stream = GlassSupportStream()
    let channel = FlutterEventChannel(
      name: "storyni/glass_support", binaryMessenger: registrar.messenger())
    channel.setStreamHandler(stream)
    stream.channel = channel
    shared = stream
  }

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    sink = events
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(changed),
      name: UIAccessibility.reduceTransparencyStatusDidChangeNotification, object: nil)
    center.addObserver(
      self, selector: #selector(changed),
      name: .NSProcessInfoPowerStateDidChange, object: nil)
    send()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    NotificationCenter.default.removeObserver(self)
    sink = nil
    return nil
  }

  /// The power notification can arrive on any thread; the channel and
  /// UIAccessibility want the main one.
  @objc private func changed() {
    DispatchQueue.main.async { [weak self] in self?.send() }
  }

  private func send() {
    sink?([
      "reduceTransparency": UIAccessibility.isReduceTransparencyEnabled,
      "lowPower": ProcessInfo.processInfo.isLowPowerModeEnabled,
    ])
  }
}
