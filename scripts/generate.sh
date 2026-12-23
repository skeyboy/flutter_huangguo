#!/usr/bin/env bash
# 全 workspace 代码生成（workspace 根运行不扫描子包，需逐模块生成）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FLUTTER="${FLUTTER_BIN:-$ROOT/.fvm/flutter_sdk/bin/flutter}"
# 优先使用已验证的 fvm 缓存 SDK
SDK="/Users/lee/fvm/versions/3.50.0/bin"
if [ -x "$SDK/dart" ]; then
  DART="$SDK/dart"
  FLUTTER="$SDK/flutter"
else
  DART="dart"
fi

echo "==> pub get"
cd "$ROOT" && "$FLUTTER" pub get

for pkg in core models network l10n player cache feed app; do
  echo "==> build_runner: $pkg"
  cd "$ROOT/packages/$pkg"
  "$DART" run build_runner build
done

echo "==> analyze"
cd "$ROOT" && "$FLUTTER" analyze
echo "ALL DONE"
