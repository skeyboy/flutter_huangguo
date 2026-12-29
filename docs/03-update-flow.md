# 应用内版本更新设计（GitHub Release / ABI APK）

## 1. 目标与边界

- 覆盖「我的」页手动检查更新 + 每天首次启动自动检查。
- 发现新版本后由用户决定「下载更新」或「忽略此版本」，不静默安装。
- Android 按当前进程 ABI 从本仓库 GitHub Release 选择对应 APK，通过应用内流式下载获取，完成后引导安装。
- 下载在应用进程内执行（关闭进度弹窗或切到后台时继续；进程被系统回收后下次重试重新下载），默认仅在 Wi-Fi 下自动下载；手动下载允许按当前网络设置选择移动网络。
- APK 走本地缓存复用；安装完成后（或升级后再次启动）清理缓存文件，避免重复下载和空间占用。
- 非 Android 平台只做版本提示，不提供 APK 下载安装。

## 2. 依赖选型（pub.dev 调研结论）

| 能力 | 库 | 版本 | 说明 |
|---|---|---|---|
| 安装未知应用权限 | `permission_handler` | ^13.1.1 | `Permission.requestInstallPackages`（Android 8+ 无弹窗，直接打开系统「安装未知应用」设置页）、`Permission.notification` |
| APK 安装 | `install_plugin` | ^2.1.0 | verified publisher，自带 FileProvider（含 cache/files/external-files/root-path），支持 Android 5–13+，返回安装结果 map |
| 应用内下载 | `dio` | ^5.11.1 | 复用业务 Dio 栈流式下载 APK，自动跟随 GitHub 302 到 release-assets 域名，失败时按序回退镜像前缀；`onReceiveProgress` 更新进度、`CancelToken` 取消、失败自动清理半成品文件 |
| 当前版本/构建号 | `package_info_plus` | ^10.2.2 | 读取真实 `versionName` / `versionCode`（替代仅靠 `--dart-define` 的写死版本号） |
| 网络类型 | `connectivity_plus` | ^7.3.2 | 判断 Wi-Fi / 移动网络 / 无网络，用于自动下载门禁和 UI 提示 |

AndroidManifest 需补充：
- `android.permission.INTERNET`（release 包必须，debug/profile 才由 Flutter 模板自动注入）
- `android.permission.REQUEST_INSTALL_PACKAGES`（Android 8+ 应用内更新必需）
- `android.permission.POST_NOTIFICATIONS`（Android 13+ 下载进度通知）

## 3. 更新源与 ABI 匹配

默认源：`https://api.github.com/repos/skeyboy/flutter_huangguo/releases/latest`（`UpdateService.updateRepo`），
可通过 `--dart-define=HG_UPDATE_REPO=owner/repo` 覆盖。

- **更新说明**：直接读取 GitHub Release 的 `body`（release notes），映射为 `ReleaseInfo.notes`，在「发现新版本」弹窗中以 Markdown 渲染；不拉取其他项目的远端说明文件，也不硬编码版本说明。
- **下载链接**：直接使用同一次 Release 的 `assets[].browser_download_url`；发布流程由 `.github/workflows/release.yml` 负责，产物与客户端匹配。资产实际托管在 `release-assets.githubusercontent.com`，该域名在部分网络会被 DNS 污染/阻断（实测设备侧 443 直接失败），下载失败时按 `HG_UPDATE_MIRRORS` 顺序回退镜像前缀转发同一 URL，见下文「应用内下载」。

版本号对比：`PackageInfo.fromPlatform().version`（回退 `appVersion`）与 `tag_name` 经 `UpdateLogic.normalizeVersion` 去掉 `v/V` 前缀与构建元数据后，按数字段逐段比较（`isNewerVersion`）。

ABI 来源：`dart:ffi` `Abi.current()`：
| Dart Abi | Android ABI | 资产名匹配关键字（优先级从高到低） |
|---|---|---|
| `Abi.androidArm64` | `arm64-v8a` | `arm64-v8a` → `arm64` → `v8a` → `aarch64` |
| `Abi.androidArm` | `armeabi-v7a` | `armeabi-v7a` → `armeabi` → `v7a` → `armv7` |
| `Abi.androidX64` | `x86_64` | `x86_64` → `x64` → `amd64` |
| `Abi.androidIA32` | `x86` | `x86` → `i686` |

Release 资产命名与 `.github/workflows/release.yml`、Android Gradle 的 `supportedAbis` 一致：
- `app-arm64-v8a-release.apk`（arm64-v8a）
- `app-armeabi-v7a-release.apk`（armeabi-v7a）
- 附属资产 `SHA256SUMS`、`*.aab` 会被 `.apk` 过滤忽略；x86/x86_64 模拟器 ABI 已按瘦身策略剔除。

不匹配 ABI 时，回退到不含 ABI 标记的通用 `.apk`（如 `app-release.apk`）；无 `.apk` 资产则提示「没有对应安装包」。

## 4. 完整业务流程

```
应用启动
  ├─ UpdateService.init()
  │    ├─ 刷新 PackageInfo 版本与当前 ABI
  │    ├─ 清理过期缓存（超过 7 天且非当前缓存记录的 APK）
  │    ├─ 注册 AppLifecycleObserver（resume 时同步下载状态/安装后清理/网络切换补检）
  │    └─ 同步本地缓存的 ReleaseInfo（离线也能显示红点）
  │
  ├─ 每日首次检查（updateStore.shouldCheckToday）
  │    └─ 请求 GitHub latest release（8s 超时）
  │         ├─ 无新版本 → 写 todayCheckKey，结束
  │         ├─ 新版本且 tag 已被忽略 → 写 todayCheckKey，结束
  │         └─ 新版本 → 写 todayCheckKey，弹「发现新版本」对话框（展示 Release body）
  │              ├─「忽略此版本」→ 记 ignoredTag，之后不再每日提示（手动检查仍可提示）
  │              ├─「稍后」→ 本次不处理，明天首启再提示
  │              └─「下载更新」→ startDownload(release: release)
  │                   ├─ 已缓存同版本同 ABI APK → 校验大小/APK 魔数 → 直接安装
  │                   └─ 未缓存 → 按 Wi-Fi 门禁启动应用内流式下载
  │
  └─ 手动检查（「我的」→「检查更新」）
       └─ 忽略 ignoredTag 限制，展示结果：
            ├─ 已是最新版本 / 检查失败
            └─ 发现新版本 → 同上决策（下载 / 忽略 / 稍后）

应用内下载（Dio）
  ├─ 默认仅 Wi-Fi（wifiOnly 门禁）；手动允许移动网络时同一路径下载
  ├─ 候选地址：GitHub 原始 URL 优先，失败后按序回退镜像（前缀 + 原始 URL）
  │    ├─ 默认镜像：https://gh-proxy.com/、https://ghproxy.net/
  │    └─ --dart-define=HG_UPDATE_MIRRORS=... 覆盖；传 none 关闭镜像回退
  ├─ Dio.download(候选地址 → 缓存目录/hg_<tag>_<abi>.apk)
  │    ├─ 自动跟随 302（github.com → release-assets.githubusercontent.com）
  │    ├─ onReceiveProgress → UpdateState(downloading/progress)
  │    └─ CancelToken：用户取消 / 重新下载时中止并删除半成品
  ├─ 每个候选完成时：校验文件存在 + 大小 + APK 魔数（PK\x03\x04）
  │    ├─ 校验失败 / 网络错误 → 删除文件，换下一个候选（日志 attempt i/n failed）
  │    └─ 校验通过 → 缓存元信息，弹「安装更新」
  ├─ 全部候选失败 → 删除坏文件与缓存元信息，提示「下载失败，请重试」
  └─ 安装：
       ├─ permission_handler 检查 Permission.requestInstallPackages
       │    └─ 未授权 → 说明弹窗 → openAppSettings()（系统未知来源设置页）
       ├─ InstallPlugin.install(path)
       └─ 返回后安排清理：
            ├─ AppLifecycle.resumed 检测版本已升级 → 删除缓存 APK
            └─ 兜底延迟清理（15s）+ 下次启动清理过期缓存
```

## 5. 关键状态与持久化（SharedPreferences）

| Key | 含义 |
|---|---|
| `hg_update_last_check_day` | 最近一次每日检查的本地日期 `yyyy-MM-dd`，保证每天仅首次启动检查 |
| `hg_update_ignored_tag` | 用户选择「忽略此版本」的 tag |
| `hg_update_wifi_only` | 是否仅 Wi-Fi 自动下载（默认 true） |
| `hg_update_cached_release` | 最近一次成功的 ReleaseInfo JSON（tag / body / assets） |
| `hg_update_cached_apk` | 缓存 APK 路径、tag、ABI、url、大小、是否完成（用于复用与清理） |

## 6. 异常与边界处理

- **GitHub API 限流/无网**：静默失败（每日检查不打扰用户），手动检查提示「检查更新失败」；不覆盖今日检查标记以便下次启动重试。
- **Wi-Fi 门禁**：自动下载时若非 Wi-Fi，提示用户可切换「使用移动网络下载」或等待 Wi-Fi；网络恢复到 Wi-Fi 时（onConnectivityChanged / onResume）自动继续排队下载。
- **ABI 无匹配包**：提示「没有对应安装包」，不下载错误架构 APK。
- **缓存损坏**：下载前/安装前校验大小与 `PK` 魔数，损坏即删除重下。
- **下载失败**：删除半成品文件与缓存元信息并提示「下载失败，请重试」，调试日志输出 `[HG Update] download failed: <原因>`；每个候选失败都打印 `[HG Update] download attempt <i> failed: <原因> (<url>)`，回退镜像时打印 `[HG Update] retry with mirror <i>/<n>: <url>`。
- **资产域名被屏蔽**：直连 `release-assets.githubusercontent.com` 失败时自动回退镜像（`HG_UPDATE_MIRRORS`，默认 `https://gh-proxy.com/`、`https://ghproxy.net/`）；镜像返回内容同样经过大小与 `PK` 魔数校验，校验失败继续换下一个候选。
- **安装权限被拒**：不删除缓存 APK，用户授权后可直接重试安装。
- **安装期间删文件风险**：系统安装器异步读取 APK，故不在 `InstallPlugin.install()` 返回瞬间删除，改为 resumed 检测版本升级后删除 + 延迟兜底 + 下次启动清理。

## 7. CI / Release 与客户端的对齐

仅保留两条工作流（原 `android-ci.yml`、`android-release.yml` 已删除，避免 push main / tag v* 双份触发）：

- `.github/workflows/ci.yml`（`CI`）：push main / PR main / manual 触发；先 `bash scripts/generate.sh` 生成代码（`*.g.dart`、`*.config.dart` 不入库）并执行静态分析与全量单元测试，随后注入可选正式签名、构建分 ABI Release APK 并上传产物。
- `.github/workflows/release.yml`（`Release`）：push `v*` / manual 触发；复用同样的代码生成与验证步骤，校验 `x.y.z` 版本号，构建 `app-arm64-v8a-release.apk` / `app-armeabi-v7a-release.apk`、AAB 与 `SHA256SUMS`，并生成 Release 正文（提交要点 + 安装包 ABI 表 + 构建信息 + 体积表）发布到 GitHub Release。

客户端 `UpdateService.fetchLatest()` 读取的正是该 Release 的 `body` 与 `assets`，因此更新说明、tag、下载链接和 APK 文件名始终与本仓库实际发布记录一致。
