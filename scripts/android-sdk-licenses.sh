#!/usr/bin/env bash
# 接受 GitHub runner 预装 Android SDK 的许可协议。
# 不再使用 android-actions/setup-android@v3：其内置 sdkmanager 会请求已下线的 `tools` 包导致失败。
set -euo pipefail

sdk_root="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [ -z "$sdk_root" ] && [ -d /usr/local/lib/android/sdk ]; then
  sdk_root=/usr/local/lib/android/sdk
fi

if [ -z "$sdk_root" ] || [ ! -d "$sdk_root" ]; then
  echo "Android SDK not found (ANDROID_HOME unset)." >&2
  exit 1
fi

sdkmanager="$(command -v sdkmanager || true)"
if [ -z "$sdkmanager" ]; then
  sdkmanager="$(ls -d "$sdk_root"/cmdline-tools/*/bin/sdkmanager 2>/dev/null | sort -V | tail -n 1 || true)"
fi

if [ -n "$sdkmanager" ]; then
  echo "Using sdkmanager: $sdkmanager"
  # 逐行输出 y 接受全部许可；sdkmanager 在已接受时会以非 0 退出，忽略即可
  (yes || true) | "$sdkmanager" --sdk_root="$sdk_root" --licenses >/dev/null 2>&1 || true
else
  echo "sdkmanager not found, skip license acceptance."
fi

echo "ANDROID_HOME=$sdk_root"
echo "ANDROID_HOME=$sdk_root" >> "${GITHUB_ENV:-/dev/null}"
echo "ANDROID_SDK_ROOT=$sdk_root" >> "${GITHUB_ENV:-/dev/null}"
