# 黄果短剧 Flutter 多模块 Workspace

> 基于 Dart Workspaces 的第三方短剧客户端 · Flutter + Riverpod + auto_route + Retrofit + freezed + slang + media_kit

[![Flutter](https://img.shields.io/badge/Flutter-3.50.0-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14.0-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)](#)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

## 一、项目简介

本项目是一个**第三方、非官方**的短剧浏览与播放客户端，采用 Flutter **Dart workspace**，将依赖注入、数据模型、加密网络、国际化、播放器、本地缓存、信息流预取与页面装配拆分为 8 个独立 package，共享同一份 `pubspec.lock`、构建配置与代码生成链路。

应用只读取第三方站点的**公开目录与视频地址**，不提供、不存储、不分发任何内容，仅供个人学习与技术研究使用（详见文末「开源协议与免责声明」）。

核心能力一览：

- 4 Tab 主壳（首页 / 发现 / 刷短剧 / 我的），基于 `auto_route` 嵌套路由与 `AutoTabsRouter`，Tab 状态保活；短剧列表为顶层路由 `/drama`
- 首页多分区内容流（Banner、原创、精选、上新、热播…）及「更多」分页页
- 发现页分类分页流、图文吃瓜、消息中心；搜索页（历史记录 + 结果分页）
- 榜单、专题与专题二级页、视频详情页（剧集选集 / 相关推荐 / 标签可点筛选）
- 「刷短剧」沉浸式全屏信息流：上下滑切换、首屏预取、播放地址 LRU 缓存、退出回到上一 Tab
- 播放器：自定义控制层、选集、倍速、进度条拖动、**播放进度记录与续播**、**横竖屏切换（按钮 + 方向键快捷键）**
- 中英文国际化、浅色/深色主题、本地快照缓存

## 二、功能说明

### 1. 主导航（4 Tab）

| Tab | 路由 | 说明 |
|---|---|---|
| 首页 | `/home` | Banner 轮播 + 原创 / 精选 / 上新 / 热播等分区，分区「更多」进入分页列表；首页数据带本地快照 |
| 发现 | `/discover` | 分类 Tab 分页视频流，入口包含吃瓜图文（`/posts`）与消息（`/messages`） |
| 刷短剧 | `/swipe` | 全屏沉浸式单视频流，上下滑切换；进入时隐藏 TabBar 与系统栏，返回或左上角退出时回到上一个非刷短剧 Tab |
| 我的 | `/mine` | 历史 / 收藏 / 点赞等个人入口 |

### 2. 二级页面

| 页面 | 路由 | 说明 |
|---|---|---|
| 搜索 | `/search` | 关键字搜索、搜索历史、结果分页加载 |
| 详情 | `/detail/:id` | 封面信息、标签（点击进入标签筛选页）、剧集选集（点击即播，默认选中上次观看集数）、相关推荐三列网格 |
| 播放 | `/play/:id/:ep` | 见下方「播放器」 |
| 分区更多 | `/more/:type/:id` | 首页任意分区的全量分页列表 |
| 标签筛选 | `/tag/:tag` | 按中文标签名筛选短剧，三列网格 + 触底分页 + 下拉刷新 |
| 榜单 | `/rank` | 热播 / 推荐 / 潜力等多榜单 |
| 专题 | `/topic`、`/topic/:slug` | 专题列表与专题二级详情 |
| 图文 | `/posts`、`/posts/:id` | 吃瓜图文列表与正文详情 |
| 消息 | `/messages` | 站内消息列表 |

### 3. 播放器（`hg_mobile` · `features/player`）

- **控制层**：点击画面显隐；播放/暂停、快进/快退、进度条拖动、倍速切换、上一集/下一集、选集底部弹层
- **进度续播**：播放中节流写入本地进度（key `hg_progress_<videoId>`，值 `{"ep":n,"pos":ms}`），暂停/切集/拖动/退出时强制落盘；再次进入详情自动选中上次集数，播放时自动 seek 续播，距片尾 2 秒内则从头播放
- **横竖屏切换**：
  - 右上角按钮切换（竖屏 ↔ 横屏），横屏进入沉浸式全屏并使用单行控制栏
  - 键盘 **方向键 ← → ↑ ↓** 均可切换横竖屏（`Focus` + `LogicalKeyboardKey.arrow*`），选集弹层关闭后自动恢复焦点
  - 横屏下系统返回 / 左上角返回先回到竖屏，再返回才退出播放页（`PopScope`）
- **播放内核**：`media_kit`（libmpv），优先直连 HLS（支持 AES-128），`/raw` 代理仅作兜底

## 三、技术栈

全部依赖按 pub.dev 官方版本解析，SDK 通过 fvm 锁定 **Flutter 3.50.0 / Dart 3.14.0**（见 `.fvmrc`）。

| 能力 | 落地模块 | 关键注解 / API |
|---|---|---|
| injectable + get_it 依赖注入 | 全模块 | `@InjectableInit()` / `@module` / `@lazySingleton` / `@Named` |
| auto_route 路由管理 | `hg_mobile` | `@AutoRouterConfig` + `RootStackRouter` + `@RoutePage()` + `AutoTabsRouter` |
| Retrofit 网络请求 | `hg_network` | `@RestApi` / `@GET` / `@Query` / `@Path` |
| freezed 实现 JSON | `hg_models` | `@freezed` + `fromJson/toJson`（freezed 4） |
| slang 国际化 | `hg_l10n` | `assets/i18n/*.i18n.json` + `TranslationProvider` + `t` |
| media_kit 视频播放 | `hg_player` | `Player` / `HgVideoView` / HLS + AES-128 直连 |
| riverpod 状态管理 | `hg_mobile` | `@riverpod`（riverpod_generator 4） |
| 本地持久化 | `hg_cache` | `shared_preferences`（首页快照 / 搜索历史 / 播放进度） |
| 信息流预取 | `hg_feed` | 首屏预取 + 播放地址 LRU 缓存 |
| build_runner 注解生成 | 全模块 | 各模块 `build.yaml` + `.g.dart` / `.gr.dart` / `.config.dart` |

## 四、模块结构

```
flutter_huangguo/
├── pubspec.yaml              # workspace 根（Dart workspaces 成员声明）
├── .fvmrc                    # Flutter 3.50.0
├── LICENSE                   # MIT
├── docs/                     # API 分析 + 架构契约
│   ├── 01-api-analysis.md
│   └── 02-architecture.md
├── scripts/generate.sh       # 一键 pub get + build_runner + analyze
├── refe/                     # 参考项目（本地分析用，已 git-ignore）
├── apps/
│   ├── mobile/               # 移动端 Flutter 应用（package: hg_mobile）：auto_route / Riverpod / Android 平台工程
│   └── desktop/              # 桌面端 Flutter 应用（package: hg_desktop）：Sidebar + 顶部 Tab + 详情双栏 / macOS·Windows·Linux 工程
└── packages/
    ├── hg_core      # 加密原语（ECDH P-256 / HKDF / AES-GCM / AES-CBC）、Token 存储、DI
    ├── hg_models    # freezed 数据模型、宽松 JSON 转换
    ├── hg_network   # Retrofit API + dx150 加密通道 + 四级回退 + Repository + EndpointResolver
    ├── hg_l10n      # slang 中英国际化资源与生成代码
    ├── hg_player    # media_kit 播放服务封装、画面控件、HLS 直连
    ├── hg_cache     # CacheService：首页快照、最近搜索、播放进度
    ├── hg_database  # SQLite 本地库
    └── hg_feed      # FeedPrefetcher：刷短剧首屏预取、播放地址 LRU 缓存
```

**依赖方向**（严格单向，禁止反向引用）：

```
apps/mobile (hg_mobile) / apps/desktop (hg_desktop)
         ├──> hg_network ──> hg_models ──> hg_core
         ├──> hg_player  ──> hg_core
         ├──> hg_l10n    ──> hg_core
         ├──> hg_cache   ──> hg_core
         ├──> hg_feed    ──> hg_network / hg_models ──> hg_core
         └──> hg_models  ──> hg_core
```

## 五、快速开始

### 环境要求

- Flutter **3.50.0** / Dart **3.14.0**（freezed 4 要求 Dart ≥ 3.13，推荐用 fvm 管理）
- Android SDK（构建 APK）；可选的 adb 真机（无线调试或 USB）
- macOS / Linux / Windows 均可开发（当前验证环境为 macOS + Android）

### 常用命令

```bash
# 1) 配置 SDK（已锁定，.fvmrc）
fvm use 3.50.0

# 2) 拉依赖
fvm flutter pub get

# 3) 代码生成（workspace 根运行不扫描子包，需逐模块生成）
./scripts/generate.sh
# 或手动：for p in core models network l10n player cache database feed; do
#   (cd packages/$p && fvm dart run build_runner build); done
#   (cd apps/mobile && fvm dart run build_runner build)
#   (cd apps/desktop && fvm dart run build_runner build)

# 4) 静态分析
fvm flutter analyze

# 5) 单元测试（加密原语 / 封面解密，4 个用例）
fvm flutter test packages/core/test/crypto_test.dart

# 6) 真实构建并安装到真机（Debug 调试包：独立包名，可与正式包同机共存）
fvm flutter build apk --debug       # 产物：apps/mobile/build/app/outputs/flutter-apk/app-debug.apk
adb install -r apps/mobile/build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -n com.huangguo.hg_app.debug/com.huangguo.hg_app.MainActivity

# 7) 按系统指令集生成优化后的 release 正式分包（包名 com.huangguo.hg_app）
cd apps/mobile
fvm flutter build apk --release --split-per-abi \
  --target-platform android-arm,android-arm64,android-x64
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
adb shell am start -n com.huangguo.hg_app/.MainActivity

# 8) 桌面端（macOS / Windows / Linux）
cd apps/desktop
fvm flutter run -d macos            # 或 -d windows / -d linux
fvm flutter build macos --release   # 产物：apps/desktop/build/macos/Build/Products/Release/hg_desktop.app
```

> **Debug / Release 共存与隔离**：`debug` buildType 使用独立 `applicationId`（`com.huangguo.hg_app.debug`）、
> `versionName` 后缀 `-debug`、桌面名称「黄果短剧·调试」；正式包保持 `com.huangguo.hg_app` / 「黄果短剧」。
> 两者可安装在同一台设备上互不覆盖；系统按 applicationId 分配独立 uid 与私有目录，
> SharedPreferences、SQLite 本地库（我的页历史/收藏/点赞）、封面与播放缓存、通知、PiP 与 Alice 悬浮窗状态完全隔离。
> 调试悬浮窗（Alice）与 adb 调试命令请使用 `.debug` 包名，避免与正式包进程/权限互相干扰。

> `scripts/generate.sh` 优先使用本机 fvm 缓存中的 3.50.0 SDK，也可通过环境变量 `FLUTTER_BIN` 指定 Flutter 可执行文件。

### GitHub CI / Release

- `Android CI` 在推送 `main` 或提交 PR 时执行静态分析、单元测试，并构建 Release 分 ABI 包与可共存的 Debug 调试包。
- `桌面端构建` 在 `verify` 通过后用构建矩阵并行产出 macOS / Linux / Windows Release 包（`desktop-macos` / `desktop-linux` / `desktop-windows` artifacts），任一平台失败不阻断其他平台。
- `Android Release` 在推送 `v*` 标签时构建 Release 分 ABI APK、AAB 以及可共存的 Debug 调试 APK（`app-debug.apk`），并上传到 GitHub Release；同时生成 `SHA256SUMS` 校验文件。
- 可手动触发：`gh workflow run android-release.yml -f tag=v1.0.0`。
- Release 产物只保留 ABI 分包，不生成通用 APK，以减少下载体积。
- 合并保留的 `ci.yml` / `release.yml` 额外提供全模块验证、R8 瘦身体积报告与 AAB 发布能力；`v*` 标签会同时触发上述发布流程。
- 可选正式签名：在仓库 Secrets 配置 `ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`；未配置时由本地构建使用 debug 签名兜底。

### 应用信息

| 项 | 值 |
|---|---|
| Android applicationId（Release） | `com.huangguo.hg_app`（应用名「黄果短剧」） |
| Android applicationId（Debug） | `com.huangguo.hg_app.debug`（应用名「黄果短剧·调试」，与 Release 同机共存） |
| 启动 Activity | `com.huangguo.hg_app/.MainActivity`（Debug：`com.huangguo.hg_app.debug/com.huangguo.hg_app.MainActivity`） |
| 支持平台 | Android；桌面端 macOS / Windows / Linux（`hg_desktop`）；iOS 未适配 |
| 本地化 | 简体中文 / English（跟随系统，可在「我的」切换） |

## 六、路由表（auto_route）

| 路径 | 页面 | 备注 |
|---|---|---|
| `/`（`MainShellRoute`） | `MainShellPage` | 嵌套子路由，初始 `home` |
| `/home` `/discover` `/swipe` `/mine` | 4 个 Tab 页 | `AutoTabsRouter` + `IndexedStack` 保活 |
| `/drama` | `DramaPage` | 短剧分类聚合列表（顶层路由） |
| `/search` | `SearchPage` | 搜索与历史 |
| `/tag/:tag` | `TagVideosPage` | 中文标签筛选 |
| `/detail/:id` | `DetailPage` | 选集、相关推荐、标签入口 |
| `/play/:id/:ep` | `PlayerPage` | 播放器 |
| `/more/:type/:id` | `SectionMorePage` | 首页分区更多 |
| `/rank` | `RankPage` | 榜单 |
| `/topic` / `/topic/:slug` | `TopicPage` / `TopicDetailPage` | 专题列表 / 二级 |
| `/posts` / `/posts/:id` | `PostsPage` / `PostDetailPage` | 图文列表 / 正文 |
| `/messages` | `MessagesPage` | 消息 |

说明：嵌套 Tab 内使用 `context.router.push(TagVideosRoute(...))` 等会通过 `AutoTabsRouter` 自动上浮到根路由栈；刷短剧全屏态通过 `ShellTabsScope`（InheritedWidget）向 Tab 页暴露当前 index 与退出回调 `onExitSwipe`。

### 桌面端路由（`apps/desktop`，auto_route 11）

| 路径 | 页面 | 备注 |
|---|---|---|
| `/`（`DesktopShellRoute`） | `DesktopShellPage` | 左侧 Sidebar 一级 Tab（浏览 / 搜索 / 片库 / 设置），`TabsRouter` + `AutoTabsRouter.builder` 保活各主 Tab 栈 |
| `/browse`（`BrowseRoute`） | `BrowsePage` | 右侧顶部 Tab，`AutoTabsRouter.tabBar` 与子路由同步 |
| `/browse/recommend` `/latest` `/hot` `/topics` | 4 个顶部 Tab 列表页 | 推荐 / 最近上新 / 热播榜 / 专题精选 |
| `/detail/:id` | `VideoDetailPage` | 右侧详情列，由 `AutoRouter.declarative` 依据选中状态渲染，与列表双栏并存 |
| `/topic/:slug` | `TopicDetailPage` | 专题详情列 |
| `/play/:id/:ep` | `PlayerPage` | 挂在根路由栈，由详情页经 `context.router.root.push` 打开并覆盖整个工作区 |
| `/search` `/library` `/settings` | 搜索 / 本地片库 / 设置 | Sidebar 的其余一级 Tab |

布局约定：宽窗口（右侧可用宽度 ≥ 1000）为「列表列 + 详情列」双栏；窄窗口或打开设置页时详情列收起，详情占满右侧。所有主 Tab、顶部 Tab、详情与播放页均由 auto_route 管理，未使用手工页面栈切换。两个关键约束：Sidebar 位于 `AutoTabsRouter.builder` 内、直接使用当次构建的 `tabsRouter`（不缓存实例、不在 `onRouterReady` 中写外部状态）；详情列 `AutoRouter.declarative` 位于 TabsRouter `RouterScope` 之外且托管 Shell 子栈，因此详情内跳转播放器必须走 `context.router.root.push`，否则触发 `!managedByWidget` 断言。

## 七、架构要点

1. **网络通道**：`hg_core` 提供 ECDH P-256 / HKDF / AES-GCM / AES-CBC 原语；`hg_network` 按 `dx150` 协议构造签名请求，并内置**四级回退**（明文直连 → 加密通道 → Worker 代理 → 本地错误态），`EndpointResolver` 负责端点探测与切换；Dio 超时收敛为 8s / 12s 以快速失败。
2. **封面解密**：列表/详情封面为 AES-CBC 密文，由网络层解密后交给 `cached_network_image` 渲染。
3. **播放地址**：优先直连原始 m3u8（AES-128 密钥由 media_kit 处理），Worker `/raw` 代理仅兜底；`hg_feed` 对刷短剧首屏做预取并对播放地址做 LRU 缓存。
4. **状态管理**：`riverpod_generator` 生成 Provider；页面数据、详情相关推荐、榜单/专题/图文均以 `@riverpod` 函数组织。异步依赖注入用 `@preResolve`，`configureDependencies()` 必须 `await`。
5. **本地缓存**：`hg_cache` 封装 `SharedPreferences`：首页快照用于秒开兜底，最近搜索用于搜索页联想，`hg_progress_<videoId>` 用于续播。
6. **UI 与系统栏**：`AppSystemUi` 统一管理 edge-to-edge、沉浸式与方向锁定（`lockPortrait` / `lockLandscape` / `resetOrientation`）；主壳在刷短剧 Tab 切换沉浸式；播放页横竖屏与返回逻辑见「播放器」；尺寸适配使用 `flutter_screenutil`。

## 八、参考项目与 API 分析

参考项目位于本地 `refe/`（已 git-ignore，不随仓库分发），仅作接口与实现分析：

| 项目 | 形态 | 参考价值 |
|---|---|---|
| `refe/Huangguo-Short-Drama-App` | uni-app x (UTS) | 最全 API 契约、dx150 加密通道、账号/互动逻辑 |
| `refe/HuangguoAPP` | Android Java + WebView + Media3 | 站点配置动态化、三级网络回退、播放器实践 |
| `refe/huangguo-web` | Cloudflare Worker + 前端 | Worker 代理接口、反爬签名、封面解密、HLS 代理 |

分析结论见 [`docs/01-api-analysis.md`](docs/01-api-analysis.md)（四档加密通道、端点总表、字段映射、图片 AES-CBC、HLS 直连优先）；架构与契约见 [`docs/02-architecture.md`](docs/02-architecture.md)。

## 九、验证情况

| 项 | 结果 |
|---|---|
| `fvm flutter analyze` | ✅ No issues found |
| 加密单元测试（`crypto_test.dart`） | ✅ 4/4 passed（HKDF / AES-GCM / 封面 AES-CBC 等） |
| build_runner（8 模块） | ✅ freezed / retrofit / injectable / slang / riverpod / auto_route 全部生成成功 |
| 真实 APK 构建 | ✅ `app-debug.apk`（含 libmpv 各架构库） |
| 真机安装与运行（Redmi K70 / Android 17，无线 adb） | ✅ 4 Tab 切换、发现→详情→返回状态保留、刷短剧全屏与退出回上一 Tab、专题二级页、相关推荐与标签筛选分页、消息/图文、播放器控制层与选集 |
| 进度续播 | ✅ 播放后写入 `hg_progress_<id>`，退出回详情自动选中上次集数，再次播放从上次位置续播 |
| 横竖屏 | ✅ 按钮切换、横屏单行控制栏与沉浸式、横屏返回先回竖屏；`adb shell input keyevent 22`（DPAD_RIGHT）切横屏、`19`（DPAD_UP）切回竖屏 |
| 性能与图标 | ✅ `cached_network_image` + 自定义解密缓存 + 内存降采样 + 灰色 SVG 占位图；SVG 图标体系与品牌启动图标；analyze 无问题、4/4 测试通过、debug APK 真机安装与快速滑动验证通过 |

> 首次真机运行还暴露并修复了两个 analyze/编译发现不了的运行时问题：缺少 `libmpv.so`（引入 `media_kit_libs_video` 并为 `MediaKit.ensureInitialized` 加兜底）、首页被 `applySiteConfig()` 串行阻塞（改为 fire-and-forget + 缩短超时）。
>
> 原则：`analyze 通过 ≠ 能编译`，每次改动至少经过 analyze → 单元测试 → 真实 APK 构建 → 真机验证。

## 十、注意点与已知限制

1. **Worker 需自建**：仓库内演示端点仅供分析，请勿共用；部署自己的 Worker 后替换 `HgApiConfig.workerBase`。
2. **源站可达性**：源站/CDN 可能按出口 IP 下发不同时长或限流，网络不佳时会落到错误态（属预期回退）。
3. **版本冲突处理**：`build_runner` 使用 2.15.0（依赖 build ^4），因 injectable / retrofit / freezed 等生成器共用 build ^4；升级 2.17 会引入 build ^5 冲突。
4. **cryptography 2.x**：API 全异步，`Ecdh.p256(length: 32)`；HKDF 无 info 参数，已按 RFC 5869 用 `Hmac.sha256()` 手写含 info 的 HKDF。
5. **libmpv 依赖**：`hg_player` 引入 `media_kit_libs_video`，APK 体积较大（约 200 MB+，含多架构原生库），发布版建议按 ABI 拆分。
6. **iOS 未适配**：Android 与桌面端（macOS / Windows / Linux）已创建平台工程；iOS 尚未适配。
7. **接口稳定性**：上游接口与签名策略可能随时调整，本项目为第三方非官方客户端，不保证长期可用。

## 十一、开源协议与免责声明

### 1. 许可证

本项目**源代码**采用 [MIT License](LICENSE) 开源（Copyright (c) 2026 flutter_huangguo contributors）。你可以自由使用、修改、分发、商用，但需保留版权声明与许可声明；软件按「原样」提供，作者不对使用后果承担任何责任。

### 2. 参考项目与致谢

本项目在接口分析、加密协议与交互设计上参考了以下公开项目，感谢原作者的工作：

| 项目 | 说明 | 许可 |
|---|---|---|
| [bei123/Huangguo-Short-Drama-App](https://github.com/bei123/Huangguo-Short-Drama-App) | uni-app x 客户端：API 契约、dx150 加密通道参考 | MIT |
| [HFPlayAI/HuangguoAPP](https://github.com/HFPlayAI/HuangguoAPP) | Android 客户端：站点配置动态化、网络回退、播放器参考 | 未声明许可证，仅作学习分析，未复制其代码 |
| huangguo-web（`refe/huangguo-web` 本地参考） | Cloudflare Worker 代理、反爬签名、封面解密、HLS 代理参考 | 未声明许可证，仅作学习分析，未复制其代码 |

第三方依赖（Flutter、Riverpod、auto_route、Retrofit、freezed、slang、media_kit、Dio、cached_network_image 等）版权归各自作者所有，遵循其各自的 MIT / BSD / Apache-2.0 等许可证，详见 `pubspec.lock` 与各包发布页。

### 3. 免责声明

1. **非官方**：本项目为第三方个人学习项目，与「黄果短剧」及其关联公司、应用商店均无任何关联，未获其授权或认可。
2. **不提供内容**：应用仅读取第三方站点公开目录与直链地址，不提供、不上传、不存储、不分发任何影视、图文内容，亦不运营任何服务器或内容源。
3. **版权归属**：所有短剧、图文、封面等内容版权归原站点及相应权利人所有；应用中的展示仅作为技术演示。
4. **仅供学习研究**：请在下载/安装后 24 小时内删除，不得用于任何商业用途或非法用途。
5. **使用风险自负**：使用本项目产生的一切后果（包括但不限于账号、设备、网络与法律风险）由使用者自行承担；请遵守所在地法律法规及原站点服务条款。
6. **侵权处理**：若权利人认为本项目存在侵权内容或引用不当，请通过仓库 Issue 联系，作者将第一时间处理（移除相关代码/文档或下线仓库）。

## 十二、参与贡献

- 提交前请确保：`fvm flutter analyze` 无问题、相关单元测试通过、涉及构建的改动完成一次真实 `flutter build apk --debug` 冒烟。
- 代码生成文件（`*.g.dart`、`*.gr.dart`、`*.config.dart`、`strings*.g.dart`）随源码提交，修改注解后请运行 `./scripts/generate.sh` 同步。
- 提交信息遵循 Conventional Commits：`feat(scope): ...`、`fix(scope): ...`、`refactor(...)`、`docs(...)`、`chore(...)`。
- 不提交任何签名文件、`local.properties`、`key.properties`、`.env` 与本机绝对路径配置。
- 新增功能请先在 `docs/` 中明确契约/方案，再按模块提交，避免跨模块大杂烩式的单次提交。

## 十三、致谢

感谢 [bei123](https://github.com/bei123)、[HFPlayAI](https://github.com/HFPlayAI) 等开源作者提供的参考实现，以及 Flutter 与所有开源依赖社区的贡献者。
