#!/usr/bin/env bash
# Linux build-host check only; never connects to a tablet.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$PWD
sdk=${PAPERPRO_SDK:-/opt/rediceable-paperpro-sdk}
sysroot="$sdk/sysroots/cortexa53-crypto-remarkable-linux"
emulator=${QEMU_AARCH64:-/opt/rediceable-paperpro-work/qemu/usr/bin/qemu-aarch64}
runtime=/home/root/xovi/exthome/appload/diceleaf
mkdir -p "$runtime" /home/root/apps/diceleaf
# These paths exist only inside the Linux emulation environment. Refuse to
# overwrite an existing runtime; all character tests use temporary directories.
if [[ ! -e "$runtime/native" ]]; then ln -s "$repo/build-paperpro/native" "$runtime/native"; fi
if [[ ! -e "$runtime/resources.rcc" ]]; then ln -s "$repo/build-paperpro/resources.rcc" "$runtime/resources.rcc"; fi
[[ $(readlink -f "$runtime/native") == "$repo/build-paperpro/native" ]]
[[ $(readlink -f "$runtime/resources.rcc") == "$repo/build-paperpro/resources.rcc" ]]
cp app/qmldir build-paperpro/native/qmldir
mkdir -p build-paperpro/validation
run() {
 "$emulator" -L "$sysroot" \
  -E "LD_LIBRARY_PATH=$sysroot/usr/lib:$repo/build-paperpro/native" \
  -E "QT_PLUGIN_PATH=$sysroot/usr/lib/plugins" \
  -E "QML_IMPORT_PATH=$sysroot/usr/lib/qml" \
  -E QT_QPA_PLATFORM=offscreen -E QT_QUICK_BACKEND=software \
  -E "REDICEABLE_WIDTH=${REDICEABLE_WIDTH:-1620}" -E "REDICEABLE_HEIGHT=${REDICEABLE_HEIGHT:-2160}" "$@"
}
targets=(rediceable-ink-autosave-tests rediceable-ink-latency-tests rediceable-pagination-ui-tests rediceable-swipe-surface-tests rediceable-controls-layout-tests rediceable-refresh-layout-tests rediceable-interaction-tests rediceable-damage-ui-tests rediceable-journal-ui-tests rediceable-theme-tests rediceable-theme-ui-tests rediceable-character-file-tests rediceable-creation-draft-tests rediceable-creation-draft-ui-tests rediceable-warlock-viewport-tests rediceable-settings-tests rediceable-settings-ui-tests rediceable-roll-tests rediceable-lazy-loading-tests diceleaf-rest-tests diceleaf-proficiency-tests diceleaf-spellcasting-tests diceleaf-defense-tests rediceable-paperpro-input-tests diceleaf-typed-notes-tests)
if (( $# )); then targets=("$@"); fi
for target in "${targets[@]}"; do
 run "$repo/build-paperpro/$target" > "build-paperpro/validation/$target.log" 2>&1
 tail -2 "build-paperpro/validation/$target.log"
done
if (( $# == 0 )); then
run "$repo/build-paperpro/rediceable-screenshots" "$repo/build-paperpro/validation" > build-paperpro/validation/screenshots.log 2>&1
tail -4 build-paperpro/validation/screenshots.log

fi
