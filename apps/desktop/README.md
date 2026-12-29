# 黄果短剧 · 桌面端（`hg_desktop`）

基于 workspace 共享业务包（`hg_core` / `hg_models` / `hg_network` / `hg_player` / `hg_cache` / `hg_database` / `hg_l10n`）的桌面客户端，支持 macOS、Windows、Linux。

## 结构

```
lib/
├── main.dart                       # Locale / DI / 播放引擎初始化
├── app.dart                        # MaterialApp.router + 主题与国际化
└── src/
    ├── di.dart                     # workspace 包依赖装配（数据库落到应用文档目录）
    ├── di_access.dart              # DI 未就绪时的安全访问
    ├── router/app_router.dart      # 全量 auto_route 路由树
    ├── shell/desktop_shell_page.dart  # 左侧 Sidebar + 右侧列表/详情双栏
    ├── providers/theme_provider.dart  # 主题偏好与详情选中状态
    ├── theme/app_theme.dart        # 桌面主题令牌
    ├── widgets/                    # SVG 图标、加密封面缓存、通用列表项
    └── features/                   # browse / detail / topic / rank / tag / author / search / library / settings / player
```

## 路由与布局（auto_route）

- 左侧 Sidebar 为一级 Tab，位于 `AutoTabsRouter.builder` 内，直接使用当次构建传入的 `tabsRouter` 切换 `BrowseRoute` / `SearchRoute` / `LibraryRoute` / `SettingsRoute`，通过 `IndexedStack` 保活各主 Tab 的独立路由栈；不缓存 `TabsRouter` 实例，也不在 `onRouterReady` 中写外部状态，避免 disposed router 与 build 期通知异常。
- 右侧顶部 Tab 位于 `BrowseRoute`：`AutoTabsRouter.tabBar` 把 `TabBar` 与 4 个子路由（推荐 / 最近上新 / 热播榜 / 专题精选）绑定；最近上新与热播榜统一采用与推荐页一致的海报网格（`GridView` + `PosterGridCard`），热播榜一次性加载榜单，最近上新支持滚动分页。
- 右侧详情列由 `AutoRouter.declarative` 渲染 `VideoDetailRoute` / `TopicDetailRoute` / `SectionMoreRoute` / `RankRoute` / `TagVideosRoute` / `AuthorRoute`，依据 `browseSelectionProvider` 与列表双栏并存；详情列内部维护导航历史栈，支持「详情 → 标签 / 作者 / 相关推荐 → 返回」与「分区更多 / 榜单 → 返回推荐页」。详情列的声明式路由位于 Sidebar `RouterScope` 之外，使用根路由子集合。
- 推荐页分区「更多」对齐移动端首页：原创 / 精选 / 上新 / 分类分区打开 `SectionMoreRoute` 分页列表，热播榜单打开 `RankRoute` 三榜切换（热播 / 推荐 / 潜力），专题列表复用顶部「专题精选」Tab；详情页标签与作者入口分别打开 `TagVideosRoute` / `AuthorRoute`。
- `PlayerRoute` 挂在根路由栈（与 `DesktopShellRoute` 同级），详情页经 `context.router.root.push` 打开并覆盖整个工作区；不可从 declarative 托管的 Shell 子栈直接 `push`，否则触发 `!managedByWidget` 断言。
- 播放链路对齐移动端：`PlaybackUrlResolver` 经 `playback` 加密通道取链（失败回退 Worker，TTL 3 分钟 + LRU 32 + 并发合并），再由启动于 `di.dart` 的本地 `HgHlsProxy` 补全 `Referer/User-Agent` 并把 m3u8 内 key / 分片 URI 重写到本地回环代理（清单缓存 3 分钟过期以避开短期签名失效）；`PlayerSession` 接入 `PlaybackErrorWatchdog` 静默卡死判定、`classifyPlaybackError` 分层恢复、`RecoveryBackoff` 指数退避与熔断，手动重试会强制重新握手取链。
- 宽窗口（右侧可用宽度 ≥ 1000）显示「列表 + 详情」双栏；窄窗口或设置页下详情占满右侧。macOS 默认窗口 1360×860、最小 1200×720；Windows / Linux 默认 1360×860。

## 常用命令

```bash
# 在 workspace 根生成代码并分析
./scripts/generate.sh

# 运行 / 构建
cd apps/desktop
fvm flutter run -d macos
fvm flutter build macos --release

# 测试（含路由结构 + Sidebar/顶部 Tab 切换 + 详情列开关用例）
fvm flutter test test
```

## macOS 签名与沙箱

`macos/Runner/*.entitlements` 关闭了 App Sandbox 并保留 `com.apple.security.network.client`
（Debug 另含 JIT 与 `network.server`）。ad-hoc 签名下启用 App Sandbox 会在 macOS 27 的 dyld
初始化阶段触发 `_libsecinit_appsandbox` SIGTRAP，导致 Dart 入口无法启动；同时 media_kit/libmpv
需要加载动态库并访问网络。自分发构建可直接使用当前配置；若后续以正式 Developer ID 签名分发或上架
Mac App Store，应重新开启沙箱并补齐对应权限（如 `com.apple.security.cs.disable-library-validation`）。
