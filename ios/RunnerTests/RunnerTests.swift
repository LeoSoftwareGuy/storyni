import XCTest

@testable import Runner

/// Not run in CI. By hand: see `docs/analytics.md`, Crash reports.
class CrashReportFilterTests: XCTestCase {
  private let secret = "Dinner with Ada in Muscat"

  private func crash(type: String) -> [String: Any] {
    [
      "$app_version": "1.2.0",
      "$device_name": "Ada's iPhone",
      "$timezone": "Asia/Muscat",
      "environment": "dev",
      "$exception_level": "fatal",
      "$exception_steps": [["message": secret]],
      "$exception_list": [
        [
          "type": type,
          "value": secret,
          "mechanism": [
            "type": "signal", "handled": false, "synthetic": false,
            "meta": ["signal": ["name": "SIGTRAP", "crash_info_message": secret]],
          ],
          "stacktrace": [
            "type": "raw",
            "frames": [["instruction_addr": "0x1", "function": "abort", "vars": secret]],
          ],
        ] as [String: Any]
      ],
      "$debug_images": [["debug_id": "A-B", "code_file": "/var/Ada/Runner.app/Runner"]],
    ]
  }

  func testNoUserTextLeavesThePhone() throws {
    for type in ["SIGTRAP", secret] {
      let sent = try XCTUnwrap(CrashReportFilter.filter(event: "$exception", properties: crash(type: type)))
      let json = String(decoding: try JSONSerialization.data(withJSONObject: sent), as: UTF8.self)
      XCTAssertFalse(json.contains("Ada"), json)
      XCTAssertFalse(json.contains("Muscat"), json)
    }
  }

  func testTypeAndStackTraceAreKept() throws {
    let sent = try XCTUnwrap(CrashReportFilter.filter(event: "$exception", properties: crash(type: "Fatal error")))
    let error = try XCTUnwrap((sent["$exception_list"] as? [[String: Any]])?.first)
    let frames = (error["stacktrace"] as? [String: Any])?["frames"] as? [[String: Any]]
    XCTAssertEqual(error["type"] as? String, "Fatal error")
    XCTAssertEqual(frames?.first?["function"] as? String, "abort")
    XCTAssertEqual((sent["$debug_images"] as? [[String: Any]])?.first?["debug_id"] as? String, "A-B")
    XCTAssertEqual(sent["environment"] as? String, "dev")
    XCTAssertEqual(sent["$app_version"] as? String, "1.2.0")
  }

  func testOnlyOurEventsAndCrashesPass() {
    XCTAssertNil(CrashReportFilter.filter(event: "$screen", properties: [:]))
    XCTAssertNil(CrashReportFilter.filter(event: "Application Opened", properties: [:]))
    XCTAssertNotNil(CrashReportFilter.filter(event: "app_opened", properties: [:]))
  }
}
