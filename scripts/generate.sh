#!/usr/bin/env bash
# 全 workspace 代码生成（workspace 根运行不扫描子包，需逐模块生成）
# 用法：bash scripts/generate.sh [--codegen-only]
#   --codegen-only：只做 pub get + build_runner，跳过最后的 flutter analyze
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CODEGEN_ONLY="${1:-}"

# 优先使用显式指定的 FLUTTER_BIN / 本地 fvm 软链，CI 中直接使用 PATH 里的 Flutter
if [ -n "${FLUTTER_BIN:-}" ]; then
  FLUTTER="$FLUTTER_BIN"
elif [ -x "$ROOT/.fvm/flutter_sdk/bin/flutter" ]; then
  FLUTTER="$ROOT/.fvm/flutter_sdk/bin/flutter"
else
  FLUTTER="$(command -v flutter)"
fi
DART="$(dirname "$FLUTTER")/dart"

echo "==> pub get ($FLUTTER)"
cd "$ROOT" && "$FLUTTER" pub get

for pkg in core models network l10n player cache database feed; do
  cd "$ROOT/packages/$pkg"
  if [ "$pkg" = "l10n" ]; then
    # slang_build_runner 的 post-process 输出与 build_runner 缓存会冲突，直接使用 slang CLI
    echo "==> codegen: $pkg (slang)"
    "$DART" run slang
  else
    echo "==> build_runner: $pkg"
    "$DART" run build_runner build
  fi
done

# 应用层（apps/mobile / apps/desktop）
echo "==> build_runner: apps/mobile"
cd "$ROOT/apps/mobile" && "$DART" run build_runner build

echo "==> build_runner: apps/desktop"
cd "$ROOT/apps/desktop" && "$DART" run build_runner build

if [ "$CODEGEN_ONLY" != "--codegen-only" ]; then
  echo "==> analyze"
  cd "$ROOT" && "$FLUTTER" analyze
fi
echo "ALL DONE"
