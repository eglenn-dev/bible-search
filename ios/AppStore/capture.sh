#!/bin/zsh
# Captures the raw App Store screenshots from the simulators, one device at a
# time (several at once overload the Mac). Each device asks one real Ask
# question. Usage: capture.sh [iphone-medium|iphone-large|ipad-13|duo-inner|duo-outer ...]
# Duo: fold or unfold it first with the button in the Simulator window.
# Then render.mjs adds the captions.
set -u
cd "${0:A:h}/.."
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
RUNTIME=com.apple.CoreSimulator.SimRuntime.iOS-27-2
TYPE=com.apple.CoreSimulator.SimDeviceType
APP=(-project GospelHelp.xcodeproj -scheme GospelHelpTour -derivedDataPath build/dd)

typeset -A device model runtime turn
device=(iphone-medium "GH iPhone 18 Pro" iphone-large "GH iPhone 18 Pro Max" ipad-13 "GH iPad Pro 13" duo-inner "GH iPhone Duo" duo-outer "GH iPhone Duo")
model=(iphone-medium iPhone-18-Pro iphone-large iPhone-18-Pro-Max ipad-13 iPad-Pro-13-inch-M5-12GB duo-inner iPhone-Duo duo-outer iPhone-Duo)
runtime=(iphone-medium $RUNTIME iphone-large $RUNTIME ipad-13 $RUNTIME duo-inner $RUNTIME-iPhone19-4 duo-outer $RUNTIME-iPhone19-4)
turn=(iphone-medium portrait iphone-large portrait ipad-13 landscape duo-inner landscape duo-outer portrait)

(( $# )) || set -- iphone-medium iphone-large ipad-13
[[ -d build/dd/Build/Products ]] || xcodebuild $APP -destination 'generic/platform=iOS Simulator' build-for-testing | tail -1

failed=0
for key in "$@"; do
    name=$device[$key]
    xcrun simctl list devices | grep -q "$name (" || xcrun simctl create "$name" $TYPE.$model[$key] $runtime[$key] >/dev/null
    xcrun simctl bootstatus "$name" -b >/dev/null
    xcrun simctl status_bar "$name" override --time 9:41 --batteryState discharging --batteryLevel 100 \
        --wifiBars 3 --cellularMode active --cellularBars 4 --operatorName ""
    rm -rf build/$key.xcresult build/raw-$key
    TEST_RUNNER_GH_STORE=1 TEST_RUNNER_GH_NAME=$key TEST_RUNNER_GH_ORIENTATION=$turn[$key] \
    xcodebuild $APP -destination "platform=iOS Simulator,name=$name" \
        -only-testing:GospelHelpUITests/StoreScreenshots -resultBundlePath build/$key.xcresult \
        test-without-building > build/$key.log 2>&1 || failed=1
    grep -E "error:|Test Case.*(passed|failed)" build/$key.log | cut -c1-240
    xcrun xcresulttool export attachments --path build/$key.xcresult --output-path build/raw-$key >/dev/null
    python3 - $key <<'P'
import json, re, shutil, sys
key = sys.argv[1]; d = f"build/raw-{key}"
for t in json.load(open(f"{d}/manifest.json")):
    for a in t["attachments"]:
        m = re.match(rf"{key}-\d+-([a-z]+)_", a["suggestedHumanReadableName"])
        if m: shutil.copy(f"{d}/{a['exportedFileName']}", f"{d}/{m[1]}.png"); print(key, m[1])
P
    [[ $key == duo-* ]] || xcrun simctl shutdown "$name"
done
exit $failed
