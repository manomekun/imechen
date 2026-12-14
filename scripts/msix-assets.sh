#!/usr/bin/env bash
# Regenerates packaging/msix/Assets from the app icon. macOS only (sips).
# The qualified names (scale-*, targetsize-*) are resolved by resources.pri,
# which scripts/package-msix.ps1 builds with makepri.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
src="$root/crates/imechen-gpui/icons/icon.icns"
out="$root/packaging/msix/Assets"

mkdir -p "$out"
find "$out" -name '*.png' -delete

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
sips -s format png "$src" --out "$work/icon.png" >/dev/null

resize() {
  sips -z "$2" "$2" "$work/icon.png" --out "$out/$1" >/dev/null
}

for scale in 100 200 400; do
  resize "Square150x150Logo.scale-$scale.png" $((150 * scale / 100))
  resize "Square44x44Logo.scale-$scale.png" $((44 * scale / 100))
  resize "StoreLogo.scale-$scale.png" $((50 * scale / 100))
done

# Without the unplated variants the taskbar and Start draw the icon on a coloured plate.
for size in 16 24 32 48 256; do
  resize "Square44x44Logo.targetsize-$size.png" "$size"
  resize "Square44x44Logo.targetsize-${size}_altform-unplated.png" "$size"
done
