#!/usr/bin/env bash
set -euo pipefail

OUT="$PWD/ios/plugins"
WORK="$RUNNER_TEMP/ios-plugins"
HEADERS="$WORK/godot-headers.zip"
mkdir -p "$OUT" "$WORK"

download_headers() {
  local tag="${GODOT_VERSION}-stable"
  curl -fsSL -o "$HEADERS" \
    "https://github.com/godot-mobile-plugins/godot-headers/releases/download/${tag}/godot-headers-${tag}.zip"
}

build_notification_scheduler() {
  local src="$WORK/notification-scheduler"
  git clone --depth 1 --branch "$NOTIFICATION_PLUGIN_REF" \
    https://github.com/godot-mobile-plugins/godot-notification-scheduler.git "$src"
  printf 'godotVersion=%s\ngodotReleaseType=stable\n' "$GODOT_VERSION" > "$src/common/config/godot.properties"
  local gradle_file="$src/ios/ios-build.gradle.kts"
  local sdk_arg='addAll(listOf("-sdk", sdk))'
  local sim_arch="if (sdk == \"iphonesimulator\") add(\"ARCHS=$(uname -m)\")"
  sed -i '' "s|$sdk_arg|$sdk_arg; $sim_arch|" "$gradle_file"
  grep -qF "$sim_arch" "$gradle_file"
  (cd "$src/common" && ./gradlew --no-daemon \
    buildiOSDebug buildiOSRelease buildiOSDebugSimulator buildiOSReleaseSimulator copyiOSBuildArtifacts)
  local gdip
  gdip=$(find "$src" -name NotificationSchedulerPlugin.gdip -path "*/ios/plugins/*" | head -n 1)
  cp -R "$(dirname "$gdip")"/. "$OUT"/
}

archive_library() {
  local project="$1" scheme="$2" config="$3" platform="$4" archive="$5"
  xcodebuild archive -project "$project" -scheme "$scheme" \
    -configuration "$config" -destination "generic/platform=$platform" \
    -archivePath "$archive" SKIP_INSTALL=NO | tail -n 20
}

build_xcframeworks() {
  local project="$1" scheme="$2" name="$3"
  for config in Debug Release; do
    local device="$WORK/$name-$config-device.xcarchive"
    local simulator="$WORK/$name-$config-simulator.xcarchive"
    local variant
    archive_library "$project" "$scheme" "$config" "iOS" "$device"
    archive_library "$project" "$scheme" "$config" "iOS Simulator" "$simulator"
    variant=$(echo "$config" | tr '[:upper:]' '[:lower:]')
    xcodebuild -create-xcframework \
      -library "$(find "$device" -name "*.a" | head -n 1)" \
      -library "$(find "$simulator" -name "*.a" | head -n 1)" \
      -output "$OUT/$name.$variant.xcframework"
  done
}

build_storekit() {
  local src="$WORK/storekit2"
  git clone https://github.com/godot-sdk-integrations/godot-storekit2.git "$src"
  git -C "$src" checkout "$STOREKIT_PLUGIN_REF"
  mkdir -p "$src/godot"
  unzip -q "$HEADERS" -d "$src/godot"
  local swift_file="$src/godot-storekit2/GodotStoreKit2Swift.swift"
  perl -0pi -e 's/if #available\(iOS 18\.4, \*\) \{.*?\} else \{/do {/s' "$swift_file"
  if grep -q "currentEntitlements" "$swift_file"; then exit 1; fi
  local header="$src/godot-storekit2/godot-storekit2.h"
  perl -pi -e 's|^(#include "core/object/ref_counted.h")$|$1\n#include "core/variant/type_info.h"|' "$header"
  grep -qF '#include "core/variant/type_info.h"' "$header"
  build_xcframeworks "$src/godot-storekit2.xcodeproj" godot-storekit2 godot-storekit2
  cp "$src/godot-storekit2/godot-storekit2.gdip" "$OUT/"
}

build_app_blocker() {
  local src="$WORK/app-blocker"
  cp -R native/ios/app-blocker "$src"
  mkdir -p "$src/godot"
  unzip -q "$HEADERS" -d "$src/godot"
  (cd "$src" && xcodegen generate)
  build_xcframeworks "$src/app-blocker.xcodeproj" app-blocker app-blocker
  cp "$src/app-blocker.gdip" "$OUT/"
}

download_headers
build_notification_scheduler
build_storekit
build_app_blocker
find "$OUT" -maxdepth 3 -name "*.a" -exec lipo -info {} \;
ls "$OUT"
