# Flutter Workspace 架构契约

> 依据 `01-api-analysis.md` 的三项目 API 事实，采用 Dart workspace（monorepo）分模块。
> 版本全部来自 pub.dev 官方最新（2026-12 查询），SDK 由 fvm 锁定 **Flutter 3.47.5 / Dart 3.13.4**（根 `.fvm/fvm_config.json`）。

## 1. 模块划分与依赖方向

```
            ┌─────────────────────────────────────────────┐
            │              hg_mobile (应用层)                 │
            │  auto_route · riverpod · injectable装配 · UI │
            └───┬────────┬────────┬────────┬────────┬──────┘
                │        │        │        │        │
        ┌───────▼──┐ ┌───▼────┐ ┌──▼─────┐ ┌──▼────┐ ┌──▼──────┐
        │ hg_network│ │hg_player│ │hg_l10n │ │hg_models│ │  (flutter)│
        │ Retrofit  │ │media_kit│ │ slang  │ │freezed  │ │           │
        └───┬───┬───┘ └───┬────┘ └─────────┘ └─────────┘
            │   │         │
            │   └─────────┼──────┐
        ┌───▼─────────────▼──┐   │
        │     hg_core         │◄──┘
        │ 加密/DI/配置/存储    │
        └────────────────────┘
```

| 模块 | 职责 | 关键技术 |
|---|---|---|
| `hg_core` | 常量、站点配置模型、加解密原语（ECDH P-256 / HKDF / AES-GCM / AES-CBC 封面）、Token 安全存储、全局 `getIt` | `cryptography` `flutter_secure_storage` `injectable` |
| `hg_models` | 卡片/首页/详情/分集/播放/分页/榜单/专题/账户等不可变模型 | `freezed` `json_serializable` |
| `hg_network` | Retrofit API 声明 + dx150 加密通道拦截器 + 四级回退客户端 + Repository 实现 | `retrofit` `dio` `injectable` `riverpod_annotation` |
| `hg_l10n` | 中英翻译资源 + slang 生成的强类型 `t` | `slang` `slang_flutter` `slang_build_runner` |
| `hg_player` | media_kit 播放器封装（直连 m3u8、倍速、续播、全屏） | `media_kit` `media_kit_video` `injectable` |
| `hg_mobile` | 路由、providers、功能页面、主题、DI 装配入口 | `auto_route` `flutter_riverpod` `injectable` |

**依赖规则**：上层依赖下层，禁止反向；`hg_core` 不依赖任何业务模块；跨模块仅通过公开 barrel（`lib/*.dart`）暴露。

## 2. 技术栈与职责边界（用户明确要求）

| 要求 | 落地位置 | 说明 |
|---|---|---|
| injectable + get_it 依赖注入 | 全模块 `@module`/`@injectable` → `hg_mobile/lib/src/di.dart` 统一 `configureDependencies()` | 服务层（API、Repository、加密、Player）走 getIt；UI 状态走 riverpod |
| auto_route 路由管理 | `hg_mobile/lib/src/router/app_router.dart` | `@AutoRouterConfig` + `RootStackRouter`，`@RoutePage()` 标注页面，`MaterialApp.router(...config())` |
| Retrofit 网络请求 | `hg_network/lib/src/api/*.dart` | `@RestApi` 声明接口，`retrofit_generator` 生成实现，Dio 拦截器注入加密通道 |
| freezed JSON | `hg_models/lib/src/*.dart` | `@freezed` + `fromJson/toJson`，`freezed 4` + `json_serializable` |
| slang 国际化 | `hg_l10n/` + `build.yaml` | `assets/i18n/*.i18n.json`，`TranslationProvider` + `Translations.of(context)` |
| media_kit 视频播放 | `hg_player/lib/src/player_service.dart` | `Player` 直连 m3u8（AES-128 原生支持），倍速/续播 |
| riverpod 状态管理 | `hg_mobile/lib/src/providers/*.dart` | `@riverpod` 注解函数/类，`riverpod_generator` 生成 `xxxProvider` |
| build_runner 注解生成 | 各模块 `build.yaml` | 所有 `.g.dart` / `.gr.dart` / `.config.dart` 由注解生成，禁止手写 |

## 3. 版本清单（pub.dev 官方最新，Dart 3.13.4 兼容校验通过）

| 包 | 版本 | SDK 约束 |
|---|---|---|
| get_it | 9.3.0 | >=3.0.0 <4.0.0 ✅ |
| injectable / injectable_generator | 3.0.0 / 3.1.4 | >=3.8 / >=3.12 ✅ |
| auto_route / auto_route_generator | 11.2.0 / 10.7.0 | ^11 = >=3.0 ✅ |
| retrofit / retrofit_generator | 4.10.0 / 10.3.4 | >=3.8 / ^3.9 ✅ |
| freezed / freezed_annotation | 4.0.3 / 3.1.0 | freezed 需 >=3.13 ✅ |
| json_annotation / json_serializable | 4.12.0 / 6.15.2 | ^3.9 / ^3.12 ✅ |
| slang / slang_flutter / slang_build_runner | 4.19.4 / 4.19.0 / 4.19.0 | >=3.3 ✅ |
| media_kit / media_kit_video | 1.2.6 / 2.0.1 | >=3.1 / >=2.17 ✅ |
| flutter_riverpod / riverpod_annotation / riverpod_generator | 3.5.0 / 4.0.8 / 4.0.10 | ^3.12 ✅ |
| dio | 5.11.1 | >=2.18 ✅ |
| build_runner | 2.17.2 | ^3.11 ✅ |
| cryptography | 2.9.0 | >=3.3 ✅ |
| flutter_secure_storage / shared_preferences | 11.2.0 / 2.5.6 | >=3.8 / ^3.11 ✅ |
| cached_network_image / flutter_screenutil | 4.1.2 / 5.9.3 | ✅ |

> `auto_route 11` 仍用 `@AutoRouterConfig` + `RootStackRouter`（官方 README 确认）；
> `injectable 3` 核心注解 `@injectable/@singleton/@lazySingleton/@module` 不变；
> `riverpod_generator 4` 仍用 `@riverpod` 生成 `xxxProvider`（官方 README 确认）。

## 4. API → 模块契约映射

| API 分组（来自 01 文档） | Retrofit 接口 | freezed 模型 | riverpod provider | 页面 |
|---|---|---|---|---|
| 首页/最新/推荐/分类/排序 | `HuangguoApi` | `HomeData, VideoCard, CategoryItem` | `homeProvider`, `categoryProvider` | home, category |
| 榜单/专题/吃瓜 | `HuangguoApi` | `RankItem, TopicDetail, PostDetail` | `rankProvider`, `topicProvider` | rank, topic |
| 搜索/联想/热词 | `HuangguoApi` | `PageResult, SuggestResult` | `searchProvider` | search |
| 详情/分集/相关/下一条 | `HuangguoApi` | `VideoDetail, EpisodeItem` | `detailProvider` | detail |
| 播放（dx150 playback） | `PlaybackApi` | `PlaybackInfo` | `playbackProvider` | player |
| 账号/互动/历史 | `AccountApi` | `UserProfile, HistoryItem, ...` | `authProvider` | mine |

## 5. 四级回退数据链（hg_network）

```
dynamicGet(path)
  ├─ 1. 明文 GET {base}{path}          → 200 JSON 直接用
  ├─ 2. dx150 加密 POST /api/{scope}/request（握手 + ECDH + AES-GCM）
  ├─ 3. Worker GET /api/{简化路径}      → 自建 Cloudflare Worker
  └─ 4. HTML 兜底解析                   → 选择器驱动（预留接口）
```

依赖注入通过 `getIt` 注入 `ApiClient`（默认 `FallbackApiClient`）；测试可替换为 mock。

## 6. 代码生成与验证命令

```bash
# 由 fvm 固定 SDK
fvm dart pub get

# 一次性生成所有注解代码（各模块 build.yaml 分别配置）
fvm dart run build_runner build --delete-conflicting-outputs

# 静态分析
fvm flutter analyze

# 真实构建验证（analyze 通过 ≠ 能编译）
fvm flutter build apk --debug   # 或 build web / ios（按环境）
```

## 7. 免责声明

客户端仅读取第三方站点公开目录，不存储/分发内容；请遵守所在地法律法规。
Worker 需用户自行部署，不共用演示端点。
