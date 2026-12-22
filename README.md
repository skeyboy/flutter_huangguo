# 黄果短剧 Flutter 多模块 Workspace

基于三个参考项目（`refe/` 下）的 API 分析，用 Flutter **Dart workspace** 分模块实现的短剧客户端。

## 一、参考项目与 API 分析

| 项目 | 形态 | 贡献 |
|---|---|---|
| `refe/huangguo-web` | Cloudflare Worker + 前端 | Worker 代理接口、反爬签名、封面解密、HLS 代理 |
| `refe/Huangguo-Short-Drama-App` | uni-app x (UTS) | 最全 API 契约、dx150 加密通道、账号/互动 |
| `refe/HuangguoAPP` | Android Java + WebView + Media3 | 站点配置动态化、三级网络回退、播放器实践 |

分析结论见 [`docs/01-api-analysis.md`](docs/01-api-analysis.md)：四档加密通道、端点总表、字段映射、图片 AES-CBC、HLS 直连优先。
架构与契约见 [`docs/02-architecture.md`](docs/02-architecture.md)。

## 二、技术栈（全部按 pub.dev 官方最新版本，fvm 锁定 Flutter 3.47.5 / Dart 3.13.4）

| 要求 | 落地模块 | 关键注解/API |
|---|---|---|
| injectable + get_it 依赖注入 | 全模块 | `@InjectableInit()` / `@module` / `@lazySingleton` / `@Named` |
| auto_route 路由管理 | `hg_app` | `@AutoRouterConfig` + `RootStackRouter` + `@RoutePage()` |
| Retrofit 网络请求 | `hg_network` | `@RestApi` / `@GET` / `@Query` / `@Path` |
| freezed 实现 JSON | `hg_models` | `@freezed` + `fromJson/toJson`（freezed 4） |
| slang 国际化 | `hg_l10n` | `assets/i18n/*.i18n.json` + `TranslationProvider` + `t` |
| media_kit 视频播放 | `hg_player` | `Player` / `HgVideoView` / HLS+AES-128 直连 |
| riverpod 状态管理 | `hg_app` | `@riverpod`（riverpod_generator 4） |
| build_runner 注解生成 | 全模块 | 各模块 `build.yaml` + `.g.dart`/`.gr.dart`/`.config.dart` |

## 三、模块结构

```
flutter_huangguo/
├── pubspec.yaml              # workspace 根（Dart workspaces）
├── .fvm/fvm_config.json      # Flutter 3.47.5
├── docs/                     # API 分析 + 架构契约
├── scripts/generate.sh       # 一键代码生成
└── packages/
    ├── hg_core      # 加密原语（ECDH P-256/HKDF/AES-GCM/AES-CBC）、Token 存储、DI
    ├── hg_models    # freezed 模型
    ├── hg_network   # Retrofit API + dx150 加密通道 + 四级回退 + Repository
    ├── hg_l10n      # slang 中英国际化
    ├── hg_player    # media_kit 播放封装
    └── hg_app       # 路由/状态/页面/DI 装配/main + Android 平台
```

依赖方向：`hg_app → {network, player, l10n, models} → hg_core`，禁止反向。

## 四、使用方式

```bash
# 1) 配置 SDK（已锁定）
fvm use 3.47.5

# 2) 拉依赖
fvm flutter pub get

# 3) 代码生成（各模块 build.yaml 分别生成；workspace 根运行不扫描子包）
./scripts/generate.sh
# 或手动：for p in core models network l10n player app; do
#   (cd packages/$p && fvm dart run build_runner build); done

# 4) 静态分析
fvm flutter analyze

# 5) 单元测试
fvm flutter test packages/core/test/crypto_test.dart

# 6) 真实构建（workspace 下需在 packages/app 内执行）
(cd packages/app && fvm flutter build apk --debug)   # 产物：app-debug.apk

# 7) 瘦身 Release 构建（R8 + 分 ABI）
(cd packages/app && fvm flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64)
```

## 四·二、GitHub Actions CI / Release

| 工作流 | 触发 | 行为 |
|---|---|---|
| `.github/workflows/ci.yml` | push `main` / PR / 手动 | 验证（`flutter analyze` + 全子包单测）→ 分 ABI Release APK 构建与体积报告 |
| `.github/workflows/release.yml` | push tag `v*` / 手动 | 验证 → 分 ABI APK + AAB 构建 → 自动创建 GitHub Release 并上传产物与体积表 |

发布方式：

```bash
git tag v1.0.0 && git push origin v1.0.0
```

可选正式签名（不配置则使用 debug 签名兜底，产物可直接安装）：在仓库 Settings → Secrets 配置
`ANDROID_KEYSTORE_BASE64`（keystore 文件 base64）、`ANDROID_KEYSTORE_PASSWORD`、
`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`，CI 会自动写入 `key.properties` 并切换正式签名。

## 四·三、体积 / 启动 / 性能优化

- **体积瘦身**：Android release 开启 R8 完整模式（`isMinifyEnabled` + `isShrinkResources` + `proguard-rules.pro`），
  `abiFilters` 仅保留 `arm64-v8a` / `armeabi-v7a`，CI 以 `--split-per-abi` 产出按架构拆分的 APK 与 AAB。
- **启动优化**：`main()` 仅保留依赖装配与语言加载在首帧前，`media_kit` 初始化与刷短剧预取后置到首帧后异步执行；
  `AppRouter().config()` 与 `ThemeData` 缓存，避免状态刷新时重建路由表。
- **运行时性能**：首页聚合与兜底请求并发化（`Future.wait`），封面内存 LRU + 缓存目录复用减少解密与磁盘 IO。

## 五、验证结果（本次交付实测）

| 项 | 结果 |
|---|---|
| `fvm flutter pub get` | ✅ 163 包解析成功 |
| build_runner（6 模块） | ✅ 全部生成成功（freezed/retrofit/injectable/slang/riverpod/auto_route） |
| `fvm flutter analyze` | ✅ No issues found |
| 加密单元测试 | ✅ 3/3 passed（HKDF/AES-GCM/CBC） |
| 真实 APK 构建 | ✅ `app-debug.apk` 构建成功（227 MB，含 libmpv 各架构库） |
| 真机安装 + 启动 | ✅ Redmi K70 (Android 17) 安装成功、进程存活、无崩溃 |

## 六、真机验证（Redmi K70 / Android 17，无线 adb）

首次真机运行暴露两个 analyze/编译发现不了的运行时问题，均已修复：

| 问题 | 现象 | 修复 |
|---|---|---|
| 缺 `libmpv.so` | `Cannot find libmpv.so` 崩溃，`MediaKit.ensureInitialized` 失败 | `hg_player/pubspec.yaml` 增加 `media_kit_libs_video: ^1.0.7`（官方聚合包，含各架构 libmpv）；并给 `ensureInitialized` 加 try/catch 兜底 |
| 首页长时间 loading | 源站不可达时 `applySiteConfig()` 串行阻塞首页 | home provider 改为 fire-and-forget 调用 `applySiteConfig()`；Dio 超时由 15/25s 降到 8/12s，四级回退快速失败并展示错误态 |

修复后验证：进程存活、无崩溃日志、`media_kit: NativeReferenceHolder: Allocated`（播放引擎正常初始化）、
四级回退日志正常（明文 GET→Worker 兜底均超时，符合"源站需自建 Worker"的预期）。

## 七、注意点

1. **版本冲突处理**：`build_runner` 用 2.15.0（build ^4），因所有生成器（injectable/retrofit/freezed 等）共用 build ^4；2.17 需 build ^5 会冲突。
2. **SDK 约束**：freezed 4 要求 Dart ≥ 3.13，故锁定 3.47.5（Dart 3.13.4）；系统全局 3.41.6 不满足。
3. **cryptography 2.x**：API 全异步，`Ecdh.p256(length: 32)`，HKDF 无 info 参数——已按 RFC5869 用 `Hmac.sha256()` 手写含 info 的 HKDF。
4. **异步 DI**：core 的 `SharedPreferences` 用 `@preResolve`，`initCore()` 为异步，`configureDependencies()` 必须 `await`。
5. **Worker 需自建**：演示端点仅供分析，勿共用；部署后替换 `HgApiConfig.workerBase`。
6. **CDN 按出口 IP 下发不同时长**：播放器优先直连原始 m3u8，`/raw` 代理仅作兜底。
7. **免责声明**：仅读取第三方公开目录，不存储/分发内容，请遵守所在地法律法规。
