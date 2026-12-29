import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private var statusItem: NSStatusItem?
  private var statusChannel: FlutterMethodChannel?
  private var playPauseItem: NSMenuItem?
  private var previousItem: NSMenuItem?
  private var nextItem: NSMenuItem?

  /// 播放页是否挂载、是否正在播放；由 Flutter 端通过 MethodChannel 同步。
  private var playerActive = false
  private var playerPlaying = false

  override func applicationDidFinishLaunching(_ notification: Notification) {
    super.applicationDidFinishLaunching(notification)
    refreshDockIcon()
    setupStatusBar()
    setupChannel()
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    // 关闭主窗口不退出应用：驻留后台，可通过菜单栏状态项重新打开或控制播放，Cmd+Q 退出。
    return false
  }

  override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    // 点击 Dock 图标时若窗口已关闭/隐藏则重新显示。
    if !flag {
      showMainWindow()
    }
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  /// 在主窗口的 FlutterViewController 就绪后建立与 Dart 端的播放控制通道。
  private func setupChannel() {
    guard statusChannel == nil else { return }
    guard let controller = mainWindow?.contentViewController as? FlutterViewController else { return }
    let channel = FlutterMethodChannel(
      name: "hg_desktop/status_bar",
      binaryMessenger: controller.engine.binaryMessenger
    )
    attach(channel: channel)
  }

  /// 由 MainFlutterWindow 在创建 FlutterViewController 后注入 MethodChannel。
  func attach(channel: FlutterMethodChannel) {
    statusChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "updatePlaybackState" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let args = call.arguments as? [String: Any] ?? [:]
      self?.playerActive = args["active"] as? Bool ?? false
      self?.playerPlaying = args["playing"] as? Bool ?? false
      self?.updateStatusMenu()
      result(nil)
    }
  }

  // MARK: - 菜单栏状态项

  private func setupStatusBar() {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    if let button = item.button {
      button.image = Self.makeStatusBarIcon()
      button.toolTip = "黄果短剧"
      button.setAccessibilityLabel("黄果短剧")
    }

    let menu = NSMenu()
    menu.autoenablesItems = false

    let showItem = NSMenuItem(
      title: "显示主窗口",
      action: #selector(showMainWindow),
      keyEquivalent: ""
    )
    showItem.target = self
    menu.addItem(showItem)
    menu.addItem(.separator())

    let playItem = NSMenuItem(
      title: "播放",
      action: #selector(togglePlayback),
      keyEquivalent: ""
    )
    playItem.target = self
    menu.addItem(playItem)
    playPauseItem = playItem

    let prevItem = NSMenuItem(
      title: "上一集",
      action: #selector(playPreviousEpisode),
      keyEquivalent: ""
    )
    prevItem.target = self
    menu.addItem(prevItem)
    previousItem = prevItem

    let nextMenuItem = NSMenuItem(
      title: "下一集",
      action: #selector(playNextEpisode),
      keyEquivalent: ""
    )
    nextMenuItem.target = self
    menu.addItem(nextMenuItem)
    nextItem = nextMenuItem
    menu.addItem(.separator())

    let quitItem = NSMenuItem(
      title: "退出黄果短剧",
      action: #selector(quitApp),
      keyEquivalent: "q"
    )
    quitItem.target = self
    menu.addItem(quitItem)

    item.menu = menu
    statusItem = item
    updateStatusMenu()
  }

  private func updateStatusMenu() {
    playPauseItem?.title = playerPlaying ? "暂停" : "播放"
    playPauseItem?.isEnabled = playerActive
    previousItem?.isEnabled = playerActive
    nextItem?.isEnabled = playerActive
  }

  /// 菜单栏模板图标：圆底 + 镂空播放三角，随系统深浅色自动反色。
  private static func makeStatusBarIcon() -> NSImage {
    let icon = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
      let circle = NSBezierPath(ovalIn: NSRect(x: 1.5, y: 1.5, width: 15, height: 15))
      let triangle = NSBezierPath()
      triangle.move(to: NSPoint(x: 7.3, y: 5.1))
      triangle.line(to: NSPoint(x: 12.7, y: 9))
      triangle.line(to: NSPoint(x: 7.3, y: 12.9))
      triangle.close()
      circle.append(triangle)
      circle.windingRule = .evenOdd
      circle.fill()
      return true
    }
    icon.isTemplate = true
    return icon
  }

  private var mainWindow: NSWindow? {
    if let window = NSApp.windows.first(where: { $0 is MainFlutterWindow }) {
      return window
    }
    return NSApp.windows.first(where: { $0.contentViewController is FlutterViewController })
  }

  // MARK: - 菜单动作

  @objc private func showMainWindow() {
    if #available(macOS 14.0, *) {
      NSApp.activate()
    } else {
      NSApp.activate(ignoringOtherApps: true)
    }
    mainWindow?.makeKeyAndOrderFront(nil)
  }

  @objc private func togglePlayback() {
    statusChannel?.invokeMethod("togglePlay", arguments: nil)
  }

  @objc private func playPreviousEpisode() {
    statusChannel?.invokeMethod("previousEpisode", arguments: nil)
  }

  @objc private func playNextEpisode() {
    statusChannel?.invokeMethod("nextEpisode", arguments: nil)
  }

  @objc private func quitApp() {
    NSApp.terminate(nil)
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
