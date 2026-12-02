import Cocoa
import Darwin
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  /// Skips the C++ static destructors that run from `exit()`.
  ///
  /// `onnxruntime_v2` bundles ONNX Runtime 1.21.0 for macOS,
  /// which aborts in `__cxa_finalize_ranges` while the process exits (SIGABRT, "mutex lock failed"):
  /// https://github.com/microsoft/onnxruntime/issues/24579.
  /// It is fixed in ONNX Runtime 1.24.1.
  ///
  /// `_exit` still terminates the process, but without running the broken finalizers.
  /// Remove this override once `onnxruntime_v2` ships ORT >= 1.24.1.
  @objc
  override func applicationWillTerminate(_ notification: Notification) {
    fflush(stdout)
    fflush(stderr)
    Darwin._exit(0)
  }
}
