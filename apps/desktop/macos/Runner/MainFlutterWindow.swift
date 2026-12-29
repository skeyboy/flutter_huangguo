import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.title = "黄果短剧"
    // 关闭窗口只隐藏不销毁，保证应用后台运行时仍可通过菜单栏/Dock 重新打开同一窗口。
    self.isReleasedWhenClosed = false
    // 桌面端左侧 Sidebar 208 + 右侧「列表 / 详情」双栏，最小宽度保证双栏可见
    self.minSize = NSSize(width: 1200, height: 720)
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(
      NSRect(
        x: windowFrame.origin.x,
        y: windowFrame.origin.y,
        width: max(windowFrame.width, 1360),
        height: max(windowFrame.height, 860)
      ),
      display: true
    )

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
