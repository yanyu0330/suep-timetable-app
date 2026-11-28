#!/bin/bash
set -euo pipefail

# Build a Mac Catalyst universal app and package it as a DMG.
# Usage: ./scripts/build-macos-dmg.sh
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="/tmp/suep-mac-build"
DERIVED="/tmp/suep-mac-release"
STAGE="/tmp/suep-dmg-stage"
OUT="$ROOT/release/SUEPTimetable-1.0-macOS.dmg"

rm -rf "$BUILD_DIR" "$DERIVED" "$STAGE"
mkdir -p "$BUILD_DIR" "$ROOT/release"

rsync -a \
  "$ROOT/SUEPTimetable" \
  "$ROOT/Config" \
  "$ROOT/SUEPTimetableWidgets" \
  "$ROOT/SUEPTimetable.xcodeproj" \
  "$BUILD_DIR/"

# The widget extension and App Group entitlements cannot be ad-hoc signed for
# Catalyst. Build the app alone, without entitlements, for local distribution.
python3 - "$BUILD_DIR/SUEPTimetable.xcodeproj/project.pbxproj" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
lines = text.splitlines(keepends=True)
out = []
for line in lines:
    if "A1B2C3D4E5F600000000000A /* Embed App Extensions */," in line:
        continue
    if "A1B2C3D4E5F600000000000C /* PBXTargetDependency */," in line:
        continue
    if line.strip().startswith("CODE_SIGN_ENTITLEMENTS = "):
        continue
    line = line.replace('SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";',
                        'SUPPORTED_PLATFORMS = "iphoneos iphonesimulator macosx";')
    line = line.replace("TARGETED_DEVICE_FAMILY = 1;", 'TARGETED_DEVICE_FAMILY = "1,2";')
    out.append(line)

text = "".join(out)
# Add Catalyst flags only to the app target configurations.
blocks = text.split("\n\t\t};")
fixed = []
for block in blocks:
    if "PRODUCT_BUNDLE_IDENTIFIER = com.shiep.timetable;" in block:
        block = block.replace(
            "PRODUCT_BUNDLE_IDENTIFIER = com.shiep.timetable;",
            "PRODUCT_BUNDLE_IDENTIFIER = com.shiep.timetable;\n\t\t\t\tSUPPORTS_MACCATALYST = YES;\n\t\t\t\tMACOSX_DEPLOYMENT_TARGET = 14.0;",
        )
    fixed.append(block)
open(path, "w", encoding="utf-8").write("\n\t\t};".join(fixed))
PY

plutil -lint "$BUILD_DIR/SUEPTimetable.xcodeproj/project.pbxproj" >/dev/null

xcodebuild -project "$BUILD_DIR/SUEPTimetable.xcodeproj" \
  -scheme SUEPTimetable-Free \
  -destination 'platform=macOS,variant=Mac Catalyst' \
  -configuration Release \
  -derivedDataPath "$DERIVED" \
  ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=YES CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='-' \
  OTHER_SWIFT_FLAGS='-Xfrontend -disable-sandbox' \
  build

APP="$DERIVED/Build/Products/Release-maccatalyst/SUEPTimetable.app"
[ -d "$APP" ] || { echo "找不到构建产物: $APP" >&2; exit 1; }

mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/上电课表.app"
ln -s /Applications "$STAGE/Applications"
cat > "$STAGE/安装说明.txt" <<'TXT'
上电课表 1.0 · macOS

1. 把「上电课表.app」拖到 Applications 文件夹。
2. 首次打开如果提示无法验证开发者：在 Finder 里右键 App → 打开。
3. 如果系统仍提示「已损坏」，在终端执行：
   xattr -dr com.apple.quarantine /Applications/上电课表.app
4. 需要 macOS 14 或更高版本；同时支持 Apple Silicon 与 Intel。
5. 这是 Mac Catalyst 版本：界面为 iPad 布局，不包含桌面小组件，数据与 iPhone 不互通。
TXT

rm -f "$OUT" /tmp/suep-mac-raw.dmg
hdiutil makehybrid -hfs -hfs-volume-name '上电课表 1.0' \
  -o /tmp/suep-mac-raw.dmg "$STAGE" >/dev/null
hdiutil convert /tmp/suep-mac-raw.dmg -format UDZO -imagekey zlib-level=9 -o "$OUT" >/dev/null
hdiutil verify "$OUT" | tail -2
shasum -a 256 "$OUT"
ls -lh "$OUT"
