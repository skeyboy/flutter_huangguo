# 本地 SQLite 存储位置与迁移说明

## 结论

本地资料库主库 `hg_library.sqlite` 最终落盘在 **App 专属外部 Documents 下的隐藏目录**：

```
/storage/emulated/0/Android/data/<applicationId>/files/Documents/.huangguo/
```

- Release：`/storage/emulated/0/Android/data/com.huangguo.hg_app/files/Documents/.huangguo/hg_library.sqlite`
- Debug：`/storage/emulated/0/Android/data/com.huangguo.hg_app.debug/files/Documents/.huangguo/hg_library.sqlite`
- `-wal` / `-shm` 由 SQLite 自动生成在同目录（`.huangguo/`），与主库同生命周期。

## 候选位置对比

| 位置 | 路径 | 权限/限制 | 结论 |
| --- | --- | --- | --- |
| 公共 Documents | `/storage/emulated/0/Documents/...` | Android 10+ 分区存储下 App 无法直接写任意公共路径，需要 SAF/MediaStore 或 `MANAGE_EXTERNAL_STORAGE`；隐藏目录对用户不可见且各 ROM 行为差异大 | 仅适合用户主动触发的“导出备份”，**不作为主库** |
| App 专属外部 Documents | `/storage/emulated/0/Android/data/<pkg>/files/Documents/.huangguo/` | `Context.getExternalFilesDir(Environment.DIRECTORY_DOCUMENTS)` 对应 Flutter `getExternalStorageDirectory()`（返回 `getExternalFilesDir(null)`）追加 `Documents`；无需任何存储权限；按 applicationId 天然隔离 Debug/Release；不在 cache 目录，清除缓存/系统清理工具通常不会清理；**卸载应用会删除** | **主方案**（不可用时回退内部目录） |
| 内部 `getApplicationDocumentsDirectory()` | `/data/user/0/<pkg>/app_flutter/hg_library.sqlite` | 同样卸载即删；风险在于用户/系统执行“清除数据”或部分 ROM 的清理工具把应用数据一并清除；并非 `cache` 目录，常规“清除缓存”不会清 | 迁移前的旧路径，保留作回退 |

`getExternalStorageDirectory()` 不是 `cache` 目录：Android 上 `getExternalCacheDir()` 位于 `Android/data/<pkg>/cache`，而 `getExternalFilesDir(null)` 位于 `Android/data/<pkg>/files`，两者分离。

## 首次迁移策略

1. 新主库已存在且非空：直接使用（幂等，不会再被旧库覆盖）。
2. 新主库不存在、旧内部库存在且非空：
   - 对旧库执行 `PRAGMA wal_checkpoint(TRUNCATE)`，把 WAL 中未落盘数据写回主文件；
   - 拷贝到同目录临时文件 `hg_library.sqlite.migrating`；
   - 对临时文件执行 `PRAGMA integrity_check`，必须全部为 `ok`；
   - 清理临时 sidecar 后原子 `rename` 成正式主库；
   - 保留旧内部库作为回退备份（不删除旧数据）。
3. 迁移/外部目录任何环节失败（目录不可写、旧库损坏、校验失败等）：删除临时文件，回退使用旧内部路径，保证 App 可用。

实现见 `packages/database/lib/src/database_storage.dart`，应用层在 `packages/app/lib/src/di.dart` 注入 `path_provider` 路径回调（`database` 包不新增 `path_provider` 依赖，`pubspec.yaml` 无改动）。
