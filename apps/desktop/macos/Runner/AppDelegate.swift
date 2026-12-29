import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationDidFinishLaunching(_ notification: Notification) {
    super.applicationDidFinishLaunching(notification)
    refreshDockIcon()
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  /// 每次启动都用应用包内最新图标刷新 Dock 图标。
  ///
  /// 重新构建后系统 Dock 仍可能显示旧图标（LaunchServices 按包路径缓存），
  /// 主动设置 `applicationIconImage` 可让本次运行立即显示当前 AppIcon。
  private func refreshDockIcon() {
    let icon: NSImage?
    if let path = Bundle.main.path(forResource: "AppIcon", ofType: "icns") {
      icon = NSImage(contentsOfFile: path)
    } else {
      icon = NSImage(named: NSImage.applicationIconName)
    }
    guard let icon else { return }
    NSApplication.shared.applicationIconImage = icon
  }
}
