#!/usr/bin/env bash
# 全 workspace 单元测试：逐个进入子包目录执行 flutter test。
#
# 注意：必须在子包目录内执行，不能在仓库根跑 `flutter test packages/xxx/test`。
# sqlite3 3.x 通过 Dart hooks（native assets）提供 libsqlite3，Flutter 以当前工作目录
# 所属包的依赖图决定运行哪些 hook；在仓库根执行时宿主包是 workspace 根（无 sqlite3 依赖），
# 原生库不会被构建，database 的测试会报 "No asset with id ...libsqlite3.g.dart"。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# 优先使用显式指定的 FLUTTER_BIN / 本地 fvm 软链，CI 中直接使用 PATH 里的 Flutter
if [ -n "${FLUTTER_BIN:-}" ]; then
  FLUTTER="$FLUTTER_BIN"
elif [ -x "$ROOT/.fvm/flutter_sdk/bin/flutter" ]; then
  FLUTTER="$ROOT/.fvm/flutter_sdk/bin/flutter"
else
  FLUTTER="$(command -v flutter)"
fi

found=0
for dir in "$ROOT"/packages/*/test "$ROOT"/apps/*/test; do
  [ -d "$dir" ] || continue
  found=1
  pkg="$(dirname "$dir")"
  echo "::group::flutter test ${pkg#"$ROOT"/}"
  (cd "$pkg" && "$FLUTTER" test test)
  echo "::endgroup::"
done
if [ "$found" -eq 0 ]; then
  echo "No test directories found."
fi
