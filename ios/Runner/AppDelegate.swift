import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // flutter_local_notifications (#65): delivers foreground notification
    // taps to the plugin.
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // The film's video export (#617).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "FilmVideoEncoder") {
      FilmVideoEncoder.register(with: registrar)
    }
    // Reduce Transparency and Low Power Mode for the glass controls (#663).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "GlassSupportStream") {
      GlassSupportStream.register(with: registrar)
    }
  }
}
