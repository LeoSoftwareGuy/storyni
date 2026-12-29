import Foundation

/// The last step before anything PostHog's iOS SDK sends leaves the phone
/// (#670). Native crash reports never pass through Dart, so this applies the
/// rules of `analytics_filter.dart` and `crash_report_filter.dart` to them:
/// the error's type and stack trace, never its message, which can quote a
/// note, a name or a link. Change them together.
enum CrashReportFilter {
  static let messageNotSent = "message not sent"

  private static let properties: Set<String> = [
    "$app_version", "$device_model", "$geoip_disable", "$lib", "$lib_version",
    "$process_person_profile", "$session_id", "environment",
  ]
  private static let frameKeys: Set<String> = [
    "abs_path", "colno", "filename", "function", "image_addr", "in_app",
    "instruction_addr", "lang", "lineno", "module", "package", "platform",
    "symbol_addr", "synthetic",
  ]
  private static let imageKeys: Set<String> = [
    "arch", "debug_id", "image_addr", "image_size", "image_vmaddr", "type",
  ]
  private static let personKeys: Set<String> = [
    "app_language", "app_version", "device_model", "plan",
  ]
  private static let swiftTypes: Set<String> = ["Assertion failed", "Fatal error", "Precondition failed"]

  /// The properties to send for `event`, or nil to drop it.
  static func filter(event: String, properties built: [String: Any]) -> [String: Any]? {
    if event == "$exception" { return crash(built) }
    // Our own events come from Dart, already filtered. The rest are the SDK's.
    return event.hasPrefix("$") || event.hasPrefix("Application ") ? nil : built
  }

  private static func crash(_ built: [String: Any]) -> [String: Any] {
    var sent = only(built, properties)
    sent["$exception_level"] = built["$exception_level"] as? String
    sent["$exception_list"] = maps(built["$exception_list"]).map(error)
    sent["$debug_images"] = maps(built["$debug_images"]).map { only($0, imageKeys) }
    if let person = built["$set"] as? [String: Any] {
      sent["$set"] = only(person, personKeys)
    }
    return sent
  }

  private static func error(_ built: [String: Any]) -> [String: Any] {
    var sent: [String: Any] = ["type": type(built["type"]), "value": messageNotSent]
    if let mechanism = built["mechanism"] as? [String: Any] {
      sent["mechanism"] = only(mechanism, ["handled", "synthetic", "type"])
    }
    if let trace = built["stacktrace"] as? [String: Any] {
      sent["stacktrace"] = [
        "type": "raw",
        "frames": maps(trace["frames"]).map { only($0, frameKeys) },
      ]
    }
    return sent
  }

  /// A type is a name in code. An NSException's can be any text.
  private static func type(_ value: Any?) -> String {
    guard let name = value as? String else { return "Error" }
    let isName = name.range(of: #"^[A-Za-z0-9_$.<>?,]{1,100}$"#, options: .regularExpression) != nil
    return isName || swiftTypes.contains(name) ? name : "Error"
  }

  private static func maps(_ value: Any?) -> [[String: Any]] {
    (value as? [Any])?.compactMap { $0 as? [String: Any] } ?? []
  }

  private static func only(_ map: [String: Any], _ keys: Set<String>) -> [String: Any] {
    map.filter { keys.contains($0.key) }
  }
}
