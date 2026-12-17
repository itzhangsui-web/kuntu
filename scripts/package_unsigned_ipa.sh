#!/usr/bin/env bash
# 把 flutter build ios --release --no-codesign 产出的 Runner.app
# 封装成未签名 IPA（Payload/Runner.app），供 Sideloadly 重签安装。
# 需在 macOS 上运行；保留 Frameworks 符号链接与可执行权限。

set -euo pipefail

ROOT="$(pwd -P)"
APP="build/ios/iphoneos/Runner.app"
OUT_DIR="build/ios/ipa"
IPA="$OUT_DIR/photo-editor-unsigned.ipa"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

fail() { echo "ERROR: $*" >&2; exit 1; }

[ -d "$APP" ] || fail "找不到 $APP，请先运行 flutter build ios --release --no-codesign"
[ -f "$APP/Runner" ] || fail "Runner.app 缺少主可执行文件"
[ -f "$APP/Info.plist" ] || fail "Runner.app 缺少 Info.plist"

# 拒绝已签名产物：Sideloadly 需要未签名的 IPA
if [ -d "$APP/_CodeSignature" ] || [ -f "$APP/embedded.mobileprovision" ]; then
  fail "Runner.app 已包含签名，请用 --no-codesign 重新构建"
fi

# 拒绝模拟器产物
if xcrun lipo "$APP/Runner" -verify_arch arm64 >/dev/null 2>&1; then
  echo "架构校验通过: arm64"
else
  fail "主可执行文件不含 arm64，可能是模拟器产物"
fi

mkdir -p "$STAGE/Payload" "$OUT_DIR"
# ditto 保留符号链接、资源分支与可执行权限
ditto "$APP" "$STAGE/Payload/Runner.app"

rm -f "$IPA"
(cd "$STAGE" && zip -qry "$ROOT/$IPA" Payload)

[ -f "$IPA" ] || fail "IPA 生成失败"
# 先落盘再 grep：pipefail 下 `unzip -l | grep -q` 会因 SIGPIPE 误报失败
unzip -l "$IPA" > "$STAGE/list.txt"
grep -q "Payload/Runner.app/Runner" "$STAGE/list.txt" || fail "IPA 结构异常"

echo "已生成: $IPA"
echo "大小: $(du -h "$IPA" | cut -f1)"
echo "下载后用 Sideloadly 拖入 IPA，填 Apple ID 即可安装。"
