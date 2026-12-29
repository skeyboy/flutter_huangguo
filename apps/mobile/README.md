# hg_mobile

黄果短剧移动端（Flutter 应用）：`auto_route` 路由、Riverpod 状态、injectable DI 装配、功能页面与 Android 平台工程。

- 运行目录：`apps/mobile`
- Dart 包名：`hg_mobile`
- Android applicationId（Release / Debug）：`com.huangguo.hg_app` / `com.huangguo.hg_app.debug`（保持不变，确保老版本可覆盖升级、本地数据不丢失）

构建与代码生成请在仓库根目录执行 `scripts/generate.sh` / `scripts/test.sh`，或在本目录执行 `fvm flutter build apk`。
