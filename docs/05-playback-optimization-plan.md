# 播放体验优化规划（对标短视频/短剧 App）

> 基线版本：`bc1303c` · 适用范围：`packages/app/lib/src/features/player`、`packages/app/lib/src/services`、`packages/player`、`packages/cache`

## 1. 目标与现状基线

当前修复已解决**单次播放的正确性与可恢复性**：

| 能力 | 落地点 | 状态 |
|---|---|---|
| 起播即纠正到上次观看集 + `startAt` 续播 | `player_resume.dart`、`player_page.dart` | 已落地（`bc1303c`） |
| 按 `videoId_ep` 独立进度，滑集不互覆 | `cache_service.dart` | 已落地（`bc1303c`） |
| 缓存命中/续播首帧兜底，不卡封面 | `video_view.dart`（`_openObserved` + duration 可读） | 已落地（`bc1303c`） |
| 错误 4xx/鉴权分类、不可恢复改「下一集/返回」 | `player_error.dart`、`player_page.dart` | 已落地（`bc1303c`） |
| 地址预解析缓存、同剧切集保留旧帧、进度单调合并、恢复计划分层、运行时指标 | 本规划 | 本次实施 |

下一阶段目标是从「不出错」走向「感觉不到播放存在」：**地址先于数据就绪、切集不闪封面、进度单调不倒退、错误按层恢复、阈值由指标驱动**。

## 2. 总体架构与推进节奏

```
用户滑集/起播
    ├─ EpisodeUrlResolver（TTL+LRU 地址预解析，命中率指标）
    ├─ MediaPrefetchService（Wi-Fi HLS 分片预取，已有）
    ├─ PlayerService（单实例常驻 open=swapSource，已有；池化待验证）
    ├─ HgVideoView（首帧确认 / 同剧保留旧帧交接）
    ├─ PlaybackMetricsCollector（内存聚合 + 周期日志）
    └─ PlaybackRecoveryPlan（分层恢复 + 退避 + 熔断）
进度状态：CacheService（按集存储 + 单调合并纯函数）→ 未来 ProgressSyncService
```

| 阶段 | 主题 | 内容 | 优先级 |
|---|---|---|---|
| 一 | 切集就绪与不闪 | 1.1 地址预解析；1.2 播放器池最小验证；1.3 同剧/跨剧切集上下文 | 最高 |
| 二 | 状态一致性与恢复纵深 | 2.1 进度模型与合并纯函数；2.2 恢复计划分层与退避；2.3 最小可观测性 | 高 |
| 三 | 跨端与推荐感知 | 3.1 云端进度同步；3.2 追剧/继续观看优先预加载 | 视产品需求 |

## 3. 第一阶段：切集就绪与不闪

### 3.1 地址预解析（`EpisodeUrlResolver`）

**认知**：切集等待常由「下一集 playUrl 未解析」而非媒体字节未到造成。现有 `FeedPrefetcher._playbackCache`（LRU 8）与 `MediaPrefetchService._playUrls`（LRU 16 代理映射）各自缓存一部分，但缺少统一 TTL、去重、预取/消费同入口与命中率观测。

| 项 | 设计 |
|---|---|
| 数据结构 | `ResolvedEpisodeUrl { videoId, episode, url, resolvedAt, ttl }` |
| Key | `videoId|episode`；LRU 容量 32（覆盖当前 + 相邻 1~2 集） |
| TTL | 3 分钟（短剧 60–90s，覆盖预取→切集窗口，压低过期风险） |
| 去重 | 同 key `_inflight` 合并；失败不写缓存 |
| 同源入口 | 预取与播放都走 `resolve(videoId, ep)`，保证缓存 key 与实际播放一致 |
| 触发 | 当前集起播且未缓冲时后台预解析下一集；`_prefetchUpcomingEpisodes` 复用同一入口 |
| 预算 | `buffering`、离线、后台或低电量时跳过新预取；预取结果 30s 未消费标记低置信度 |

**验收**：连续切 10 集，第 2–10 集地址缓存命中率 ≥ 80%；命中路径不再等待加密取链 RTT。

### 3.2 播放器池（待平台最小验证，本次不启用）

现有 `PlayerService` 是 `@lazySingleton` 单 `Player` 常驻，`play()` 即在已有实例上 `open(Media(url))`，**已具备 `swapSource`（不 dispose/create）的基础**。完整 `PlayerPool` 需先验证 media_kit 1.2.6 在 Android/iOS 上 `open` 复用纹理、不重建 surface、无旧帧残留：

| 项 | 设计（后续批次） |
|---|---|
| 池大小 | 3（当前 + 预加载 + 应急/交接）；`onTrimMemory(RUNNING_CRITICAL)` 收缩到 1 |
| 绑定键 | URL / `videoId:ep`，滑回已看集直接命中已有 buffer |
| 淘汰 | LRU；预加载槽位仅服务下一集，缓冲/后台/低电时暂停 |
| 回退 | `swapSource` 有残留帧时退化为「切换活跃槽位 + 暂停旧槽位」，不 dispose |

**验收**：连续滑 20 集 `Player` 创建次数 ≤ 3，切集 P90 首帧耗时下降 ≥ 40%。

### 3.3 同剧切集上下文（保留旧帧）

| 切集类型 | 判定 | 旧帧处理 | 兜底 |
|---|---|---|---|
| `sameSeries` | 同一 `videoId` 内切集 / 自动连播 | 保留 surface 最后一帧，不盖封面；新集首帧信号就绪后接管（原生 surface 重置期约 0.6s 黑场，见 8.3） | 交接上限 10s（覆盖慢网首帧），超时才恢复封面；失败立即解除 |
| `crossSeries` | 不同 `videoId` / 冷启动 / 跨剧跳转 | 正常重置 + 封面占位 | — |

**实现约束**：同剧交接期间不得触发 `HgVideoView` 全局重置与 `Opacity(0)`；`_openObserved` 首帧兜底仅用于 crossSeries/冷启动。

**验收**：同剧连切 5 集逐帧检查无黑帧、无封面闪现；跨剧允许封面，控制层全程可交互。

## 4. 第二阶段：进度一致性、恢复纵深与指标

### 4.1 进度模型与单调合并

```dart
class EpisodeProgress {
  final String videoId;
  final int episode;
  final Duration position;
  final DateTime updatedAt;
  final String? deviceId;
  final int? revision;
  final bool placeholder; // 起播 0 占位，不覆盖真实进度
  final bool reset;       // 用户显式从头播放，允许覆盖单调规则
}
```

合并规则（纯函数 `mergeEpisodeProgress`，无平台依赖，可单测）：

1. 同 `videoId+episode`：`position` 取更大值，除非 `reset=true`；
2. `placeholder=true` 且已有非占位记录：不覆盖；
3. 跨集按各自 key 独立存储，**集数更大的进度不被同集 max 规则拖住**；
4. 「继续观看」指向集数最大的未完成集，而非 `updatedAt` 最近集。

**验收**：`progress_merge_test.dart` 覆盖同集取大、占位不覆盖、跨集独立、`reset` 例外、乱序合并。

### 4.2 `PlaybackRecoveryPlan` 分层恢复

```dart
enum RecoveryAction { retrySameSource, switchSource, resetIdentity, nextEpisode, exit }

class PlaybackRecoveryPlan {
  final RecoveryAction primary;
  final RecoveryAction? secondary;
  final bool automatic;
  final Duration? backoff; // 指数退避 1→2→4→8s + 抖动，最多 5 次
  final String? userMessageKey;
}
```

| 错误类别 | 判定线索 | 恢复计划 |
|---|---|---|
| 传输层瞬时 | 超时、5xx、空响应 | `retrySameSource` + 退避 |
| 身份/鉴权可恢复 | 401/403 非下架 | `resetIdentity` → `retrySameSource` 一次 |
| 线路/解码层 | `player.stream.error` 解码/编码不兼容 | `switchSource`（切备用线路/源降级链） |
| 内容层不可恢复 | 404/410/下架 | `nextEpisode` / `exit`，不自动重试 |

**熔断**：同一身份/线路 60s 内连续失败 ≥ 3 次，暂停自动重试并直接走 `switchSource`，避免限流下消耗身份信誉。

**自动源降级链与 mpv `reconnect` 参数**：依赖平台验证，列为后续批次；本次先落地计划判定、退避与「切换线路重试」入口。

**验收**：四类错误映射单测；连续失败触发熔断；切换线路按钮可强制重测线路并重试。

### 4.3 最小可观测性（`PlaybackMetricsCollector`）

内存聚合 + 每 60s 结构化日志，不引入重型 SDK：

| 指标 | 埋点 | 分桶 |
|---|---|---|
| 起播耗时（play→首帧） | `PlayerPage` 起播开始 → `onFirstFrame` | 冷起 / 地址缓存命中 |
| 切集耗时（触发→首帧） | `_switchEpisode` → `onFirstFrame` | sameSeries / crossSeries |
| 地址预解析命中率 | `EpisodeUrlResolver` | 短剧 / 长内容 |
| 缓冲占比 | `bufferingStream` 累计 / 播放时长 | Wi-Fi / 蜂窝 |
| 恢复动作分布 | 错误弹层按钮点击与重试成功率 | 错误类别 |

**验收**：日志/开发面板可见上述指标，用于校准 TTL、预取窗口与退避参数。

## 5. 第三阶段：跨端同步与推荐感知预加载

| 主题 | 设计 | 开关 |
|---|---|---|
| 云端进度同步 | `ProgressSyncService` 上报/拉取 `EpisodeProgress`（带 deviceId/revision），复用 4.1 合并纯函数；服务端条件更新保证单调，离线双向合并 | 产品有跨端需求时启用 |
| 追剧感知预取 | 优先预取追剧列表下一集与「继续观看」目标地址 + 前 500KB–2MB 媒体 | 有追剧列表时启用 |
| 推荐流预取 | 当前项流畅时预取推荐下一项，快速滑动取消旧任务 | 推荐流场景 |
| 行为排序 | 基于指标中的跳过模式/观看时长排序预取目标 | 指标充足后再做，不做无数据 ML |

## 6. 风险与回退

| 风险 | 缓解 |
|---|---|
| `swapSource` 在部分平台残留旧帧 | 先做最小验证；异常回退槽位切换，不 dispose；同剧交接 10s 超时兜底封面 |
| 预取地址 TTL 过期命中失效直链 | TTL 3min 覆盖典型窗口；失效时立即刷新并计入指标 |
| 池/多级预取在低端机占内存与带宽 | 池可收缩、预加载槽位仅 1 个、缓冲/后台/低电暂停 |
| 恢复退避/熔断误伤正常重试 | 仅对自动重试生效，用户手动按钮始终可用；熔断 60s 后自动解除 |
| 进度单调规则与「从头播放」冲突 | `reset=true` 显式例外；起播 0 带 `placeholder=true` |

## 7. 本次实施范围与验收

按「低风险、强感知、可单测」原则，本次落地：

1. `EpisodeUrlResolver`：地址预解析缓存（TTL 3min / LRU 32 / `_inflight` 去重 / 指标），接入 `PlayerPage` 播放与预取同入口；
2. `EpisodeProgress` + `mergeEpisodeProgress` 纯函数，接入 `CacheService` 单调合并；
3. `PlaybackRecoveryPlan` 分层判定 + 退避 + 熔断状态机，错误弹层增加「切换线路重试」；
4. `PlaybackMetricsCollector` 最小指标采集与周期日志；
5. 同剧切集上下文 `EpisodeSwitchContext` 与 `HgVideoView` 保留旧帧实现（GlobalKey 跨 item 复用 State + 10s 超时兜底）。

**未启用项**：完整 `PlayerPool`、自动源降级链、云端同步、推荐感知预加载 —— 均已在上述章节给出接口、阈值、验收与回退，待平台验证/指标/产品开关后按节奏推进。

**本次验证**（实施完成后回填）：`flutter analyze`、`scripts/test.sh` 全 workspace 单测、Android debug APK 构建；真机验证受限于当前 `adb` 无在线设备。

## 8. 本次落地映射与验证结果

### 8.1 代码落地映射

| 规划项 | 落地文件 | 关键行为 |
|---|---|---|
| 1.1 地址预解析 | `packages/app/lib/src/services/episode_url_resolver.dart`、`packages/feed/lib/src/feed_prefetcher.dart`、`player_page.dart` | `resolve` 统一入口（TTL 3min / LRU 32 / `_inflight` 去重 / 失败不缓存）；预取与播放同 key；`prefetch` 复用 `_prefetchStillWanted` 窗口；`forceRefresh` 前先 `invalidatePlayback` 失效上游缓存 |
| 1.3 同剧切集上下文 | `episode_switch.dart`、`video_view.dart`、`player_page.dart` | `sameSeries` 保留旧帧（`holdPreviousFrame`），`HgVideoView` 不清空 `_frameReady`、不撤 opacity；新集 `_paramsReady` + 起播/缓冲/尺寸信号后接管；`GlobalKey` 跨选集 item 复用同一 State（保留首帧与流订阅），迁移时不重置布防；页面 10s 超时兜底恢复封面；`crossSeries`/冷启动走封面 |
| 2.1 进度模型 | `packages/cache/lib/src/episode_progress.dart`、`cache_service.dart` | `mergeEpisodeProgress` 单调合并（取大 / placeholder 不覆盖 / reset 例外 / 跨集独立）；`CacheService` 落盘带 `at/device/rev/placeholder`；`_persistProgress` 检测大幅回退按 `reset` 覆盖 |
| 2.2 恢复计划 | `player_error.dart`、`player_page.dart` | `classifyPlaybackError` 五类动作映射；`RecoveryBackoff` 指数退避 + 3 次/60s 熔断；瞬时失败自动同源重试；错误弹层新增「切换线路重试」（`forceReprobe` + `clearSessions` + 强制刷新取链） |
| 2.3 指标 | `playback_metrics.dart`、`player_page.dart`、`episode_url_resolver.dart` | 起播（urlCacheHit/Miss）、切集（sameSeries/crossSeries）、地址命中率、缓冲占比、恢复动作计数；60s 周期日志，内存 200 样本 p50/p90 |

### 8.2 流程理论分析（一次切集的完整时序）

1. 用户滑动/点击下一集 → `_switchEpisode` 先落盘当前集进度（若位置大幅回退标记 `reset`），`decideEpisodeSwitch` 判定 `sameSeries`，旧帧若已就绪则开启 `holdPreviousFrame` 并挂 10s 超时定时器；
2. `_load` 计时开始，`EpisodeUrlResolver.resolve` 先命中预解析地址（命中率写入指标），未命中则与详情并行取链并在随后预取下一集地址与媒体；
3. `_startPlay` 在常驻 `Player` 上 `open` 新源（`playGeneration` 递增），`HgVideoView` 收到代数变化后进入保持态：旧帧继续可见、不触发全局重置与 `Opacity(0)`；
4. 新源解码参数到达并出现位置推进/缓冲结束/尺寸刷新任一信号 → `onFirstFrame` 回调，页面解除保持、记录切集耗时并重置退避成功状态；
5. 若 10s 内仍无首帧 → 页面超时解除保持，`HgVideoView` 回到常规布防（封面占位 + 2s 原生兜底），避免无限停留旧帧；首帧到达即解除，不闪封面；
6. 失败路径：`classifyPlaybackError` 给出分层动作，瞬时/5xx 在退避窗口内自动重试；连续 3 次/60s 熔断后停止自动重试，用户可见「重新解析 / 切换线路重试 / 下一集 / 返回」；
7. 进度写入：正常推进走单调取大，起播 0 占位不覆盖真实进度，显式回拖/重播通过 `reset` 覆盖，保证跨端乱序与本地重看语义一致。

### 8.3 验证结果

| 验证项 | 结果 |
|---|---|
| `fvm flutter analyze` | 通过，No issues found |
| `scripts/test.sh`（全 workspace 子包单测） | 全部通过（含新增 `player_error_test.dart`、`episode_url_resolver_test.dart`、`progress_merge_test.dart`） |
| Android debug APK 构建 | 通过：`✓ Built build/app/outputs/flutter-apk/app-debug.apk`（42.0s，仅存量插件 KGP 迁移告警） |
| 真机验证 `192.168.1.10:41557`（Redmi vermeer） | 已连接并安装 debug APK：① 缓存历史续播：`16882` 第 1 集落盘 `30.347s` → 进播放页 5s 后 `35.014s` → 20.8s 后 `51.147s`（=30.347+20.8），进度条约 37% 与 51.1/139s 吻合；② 同剧切集（录屏抽帧 10fps，`20140` 第 1→2 集）：`CoverImage` 占位全程未出现，旧集画面保持至新集画面接管，总切换约 1.5s（`startPlay`→`hold release`）；修复前 `16882` 1→2→3 集可见封面+白屏残影，加 `GlobalKey` 复用 State 后仍因 2s 超时闪封面，放宽 `holdTimeout` 至 10s 后消除；③ 已知残余：新集 `open` 时原生 surface 重置会清空旧帧，旧集画面结束到新集首帧出画之间存在约 0.6s 黑场（6.1s–6.6s 抽帧为纯黑），非封面闪回，后续可用末帧快照覆盖消除；④ 周期指标日志正常打印 `[HG PlaybackMetrics]`，无 Flutter 异常 |

### 8.4 边界闭合复核（回应评审缺口）

| 评审缺口 | 代码事实核对 | 本轮处理 |
|---|---|---|
| 一、媒体数据预加载 | 已存在：`MediaPrefetchService` + `HgHlsProxy` 在 Wi-Fi 下预取后续 1~2 集的 HLS 清单、AES-128 key、init map 与前 3 个分片（约 15s），代理 URL 与播放地址同源；未启用多实例 `PlayerPool`，统一单常驻播放器，不存在槽位 LRU 淘汰 | 无需新增；数据层命中率指标待代理暴露命中计数后补 |
| 二、forceRefresh 交互 | `EpisodeUrlResolver.resolve(forceRefresh: true)` 为三段式：先 `_cache.remove(key)` 跳过自身 TTL → `_onInvalidate` 失效上游 `FeedPrefetcher` → 重新 `_loader` 取链并写回；单测「强制刷新跳过缓存并通知上游失效」已锁定 | 无需改代码；复核确认语义闭合 |
| 三、连续快速切集 | 超时定时器本就会在新一轮 `_switchEpisode` 先取消、`_loadToken` 防串扰；真实缺口是第二次快速切集时 `_load` 已把 `_textureFrameReady` 清零导致 `holdFrame=false` 瞬间闪封面 | 新增 `shouldHoldPreviousFrame`（交接保持态 `alreadyHolding` 继续保留旧帧）；`HgVideoView.didUpdateWidget` 在交接期 `mediaKey` 变化改为 `_armGeneration(preserveHold: true)`，递增代数并重建订阅，防上一集参数/位置事件误判首帧；单测覆盖 |
| 四、回拖 reset 阈值 | 原实现 `pos < _lastPersistedPosMs - 2000` 过于敏感（回看 >2s 即重置） | 新增 `shouldResetProgress`：回到本集开头 5% 内，或回退量 ≥ 时长 50% 才 reset；时长未知保守处理（回到开头且看过 ≥30s）；仅影响当前集单集键与作品最近索引，不动其他集；5 条单测覆盖「回看 30s 不重置 / 回看 70% 重置 / 回到开头 / 前进 / 未知时长」 |
| 五、熔断半开 | 原实现窗口到期后直接全量放开（`_attempts` 未清、无探测门） | `RecoveryBackoff` 增加半开态：窗口结束仅放行一次探测（base+jitter），探测失败按 2/4/8 倍延长熔断窗口，`recordSuccess` 清零；单测覆盖探测放行/失败延长/成功恢复 |
| 六、静默自动重试无感知 | `_load` 重试期间只显示居中转圈，退避多轮时无明确状态 | `_autoRetryCount` 记录自动重试调度次数，`>1` 且加载中显示顶部「重连中…」轻量胶囊（`IgnorePointer` 不阻挡控制层，不盖封面）；zh/en 新增 `player.reconnecting`；首帧成功清零，手动重试/切线路/切集重置 |
| 七、指标缺口 | 地址命中/起播/切集/缓冲/恢复动作已有；缺自动重试结果与数据层命中率 | 新增 `autoRetry: {attempts, recovered, recoveryRate}` 并接入调度与恢复；数据预加载命中率待 `HgHlsProxy` 暴露命中计数；自动源降级链未启用故无降级成功率 |
| 八、切集状态机测试 | 状态机已抽为纯函数（`decideEpisodeSwitch` / `shouldHoldPreviousFrame` / `shouldResetProgress` / `RecoveryBackoff`），单测锁定连续切集与半开边界 | 真机纹理/平台视图无法在 widget test 渲染，`HgVideoView` 布防状态机靠真机录屏抽帧回归；如需可后续补 FakeService 注入的 widget test |

本轮相关测试（`player_error_test.dart` / `progress_merge_test.dart` / `episode_url_resolver_test.dart`）43 项全部通过，`scripts/test.sh` 全 workspace 通过，`fvm flutter analyze` 无问题。

## 9. 评审对标：播放架构建议 vs 仓库现状与本轮处理

> 2026-12-29 对照最新 `main`（`a39a506`）复核评审提出的「播放器池 / 媒体预热 / 会话编排 / 弱网韧性」。

### 9.1 区分结论（评审判断 vs 实际代码）

| 评审判断 | 仓库实际 | 结论 |
|---|---|---|
| 预取仅停留在「URL 解析与缓存」 | 已有 `MediaPrefetchService` + `HgHlsProxy`：Wi-Fi 下预取 HLS 清单、AES-128 key、init map 与前 8 个分片到磁盘，播放经本地代理命中缓存；`EpisodeUrlResolver` 另负责地址 TTL 128 | 部分不成立；真实缺口是**蜂窝完全无预热**、**命中率无指标**、**预热深度固定** |
| 单播放器模型，无实例池 | 属实：`PlayerService` 单常驻 `Player`，`media_kit 1.2.6` 无 `swapSource`、`VideoController.player` 为 final；`player_slot_benchmark.dart` 已备 debug 双实例基准入口 | 属实，需数据决策；本轮完成真机基准（见 9.2） |
| 缺少会话编排层 | 部分属实：预取队列/取消/去重/串行在 `MediaPrefetchService`，但「池分配、音频焦点、切换状态机」尚无独立编排器 | 属实；本轮先抽出可测的 `PlaybackPrefetchPolicy`，完整 `PlaybackSessionCoordinator` 与 2 槽池同批实现 |
| 弱网无自适应/降级 | 已有错误看门狗、`classifyPlaybackError` 分层恢复、退避熔断、备用线路 `switchToBackup`；预取已覆盖最高与最低码率变体（libmpv 自身 ABR）；缺蜂窝轻量预热 | 部分不成立；本轮补齐蜂窝自适应轻量预热 |
| 预取无命中率指标 | 指标已有起播/切集/地址命中率/缓冲占比/自动重试/恢复动作；缺数据层预取命中率 | 属实；本轮补齐 |

### 9.2 P0 真机基准结果（Pixel 3 `8AHX0T4CY`，剧集 12《神瞳觉醒 第一季》，Wi-Fi 直连 HLS，3 轮）

| 场景 | 可见首帧（切槽位 / open→首帧） | 播放恢复推进 | 备注 |
|---|---|---|---|
| 单实例 `open` 换源（现状基线） | p50 **1731 ms**（1616 / 1731 / 1796） | p50 **1540 ms** | `open` 返回 ~70ms，参数/rect ~1.5s，就绪靠缓冲结束信号 |
| 双实例预热切槽位（备槽静音预热→暂停→切换可见槽位） | p50 **32.9 ms**（28 / 33 / 49） | p50 **137 ms**（54 / 137 / 206） | 备槽预热 p50 1945 ms；3 轮中 1 轮走 2s 兜底仍 28ms 可见 |

结论：**2 槽池收益成立**（切集感知等待约从 1.7s 降至 30–50ms，约 -98%），值得进入实现阶段；实现需双 `Player` + 双 `VideoController` 槽位切换（非 `swapSource`），并联动 `HgVideoView` 首帧确认、同剧旧帧交接、进度/错误恢复、poster 截帧与 PiP，属于下一阶段架构演进，本轮不直接改内核以控制回归风险。

### 9.3 本轮已落地改动

| 项 | 落地 | 验证 |
|---|---|---|
| P1 自适应媒体预热 | `media_prefetch_service.dart`：新增 `PrefetchNetwork` 与纯策略 `PlaybackPrefetchPolicy`（Wi-Fi 最多 8 片；蜂窝仅 priority 0/1 最多 2 片；离线 0 片）；蜂窝下仅已预热地址走本地代理，其余直连 | `media_prefetch_service_test.dart` 新增蜂窝/低优先级/离线/策略 4 例通过 |
| P1/2.3 预取命中率与流量指标 | `HgHlsProxy.prefetch` 结果新增 `cacheHits`；`PlaybackMetricsCollector.recordMediaPrefetch` 汇总 `mediaPrefetch: {segments, cacheHits, cacheHitRate, bytesFetched}` 写入周期日志 | `playback_metrics_test.dart` 通过 |
| P2 策略层先行 | 预取深度/是否代理判定收敛为纯函数策略，后续 `PlaybackSessionCoordinator` 直接复用 | 策略单测 |
| P3 | 备线路切换 + 错误恢复链已存在；libmpv ABR 与高低码率变体预取已覆盖；预取失败不阻塞正片（代理不可用回退直连） | 既有测试 |
