#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"

if ! xcodebuild -showsdks >/dev/null; then
    echo "请先打开 Xcode 完成许可确认和组件安装，然后重新运行。"
    exit 1
fi

device=$(xcrun simctl list devices available | awk '
    /^-- / { supported = ($2 == "iOS" && int($3) >= 17) }
    supported && /iPhone/ {
        id = $(NF - 1)
        gsub(/[()]/, "", id)
        if ($NF == "(Booted)") active = id
    }
    END { print active ? active : id }
')
if [[ -z "$device" ]]; then
    echo "请在 Xcode 中安装 iOS 17 或更新的 iPhone 模拟器。"
    exit 1
fi

xcodebuild -project Halfly.xcodeproj -scheme Halfly -configuration Debug \
    -destination "platform=iOS Simulator,id=$device" -derivedDataPath "$PWD/DerivedData/Halfly" \
    -quiet build
if ! xcrun simctl list devices booted | grep -q "$device"; then
    xcrun simctl boot "$device"
fi
developer=$(xcode-select -p)
if [[ -d "$developer/../Applications/DeviceHub.app" ]]; then
    open -a "$developer/../Applications/DeviceHub.app"
else
    open -a "$developer/Applications/Simulator.app" --args -CurrentDeviceUDID "$device"
fi
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$PWD/DerivedData/Halfly/Build/Products/Debug-iphonesimulator/Halfly.app"
xcrun simctl launch --terminate-running-process "$device" com.rousong.halfly
