#!/usr/bin/env bash
# Builds the ffmpeg.exe bundled in the Microsoft Store edition and packs the
# Corresponding Source the GPL requires us to offer alongside it.
#
# Usage: scripts/build-ffmpeg-windows.sh OUT_DIR
#   OUT_DIR/ffmpeg.exe
#   OUT_DIR/licenses/<port>.txt        copyright files of every port linked in
#   OUT_DIR/ffmpeg-source.tar.gz       patched sources + vcpkg recipes
set -euo pipefail

out=$(mkdir -p "$1" && cd "$1" && pwd)
triplets=$(cd "$(dirname "$0")/../packaging/vcpkg-triplets" && pwd)

# Newer than the 2026.10.16 tag .github/actions/libheif uses: dav1d before 1.5.5
# does not compile with the MSVC 14.52 on windows-latest (__has_include_next).
vcpkg_ref=74f5ea45ca78988784b810ad9bbb148ea7ff76d8
# Static CRT, so ffmpeg.exe runs without the VC++ runtime.
triplet=x64-windows-static-release
# Only what imechen asks ffmpeg for: x264 (mp4/mov/avi/flv, animations),
# libvpx-vp9 + libopus (webm), zlib (PNG frames), dav1d (AV1 input).
# version3: GPLv3 section 6(d) allows the source to be offered from a different
# server than the binary (GitHub releases vs. the Store); GPLv2 section 3 does not.
features=core,ffmpeg,avcodec,avformat,avfilter,swresample,swscale,gpl,version3,x264,vpx,opus,dav1d,zlib

root="${RUNNER_TEMP:-$(mktemp -d)}/vcpkg-ffmpeg"
if [ ! -x "$root/vcpkg.exe" ]; then
  git init -q "$root"
  git -C "$root" fetch -q --depth 1 https://github.com/microsoft/vcpkg "$vcpkg_ref"
  git -C "$root" checkout -q FETCH_HEAD
  "$root/bootstrap-vcpkg.bat" -disableMetrics
fi

# No --clean-after-build: the patched source trees under buildtrees/ are what goes into the source archive.
if ! "$root/vcpkg.exe" install --overlay-triplets="$triplets" "ffmpeg[$features]:$triplet"; then
  # The build logs stay on the runner otherwise.
  find "$root/buildtrees" -maxdepth 2 -name '*-out.log' -newer "$root/vcpkg.exe" -print0 |
    xargs -0 -I{} sh -c 'echo "::group::{}"; tail -n 80 "{}"; echo "::endgroup::"'
  exit 1
fi

cp "$root/installed/$triplet/tools/ffmpeg/ffmpeg.exe" "$out/ffmpeg.exe"

# Host-only helpers (vcpkg-cmake etc.) are installed for the host triplet and never linked in.
ports=$("$root/vcpkg.exe" list | awk -v t=":$triplet" '$1 !~ /\[/ && substr($1, length($1) - length(t) + 1) == t { print substr($1, 1, length($1) - length(t)) }')
echo "ports linked into ffmpeg.exe: $ports"

mkdir -p "$out/licenses"
src=$(mktemp -d)
mkdir -p "$src/vcpkg-triplets"
cp "$triplets/$triplet.cmake" "$src/vcpkg-triplets/"
for port in $ports; do
  cp "$root/installed/$triplet/share/$port/copyright" "$out/licenses/$port.txt"
  mkdir -p "$src/vcpkg-ports/$port" "$src/$port"
  cp -R "$root/ports/$port/." "$src/vcpkg-ports/$port/"
  # Ports that only wrap a header or a prebuilt tool have no extracted source tree.
  if [ -d "$root/buildtrees/$port/src" ]; then
    cp -R "$root/buildtrees/$port/src/." "$src/$port/"
  fi
done

cat >"$src/README.txt" <<EOF
Corresponding Source for the ffmpeg.exe in the Microsoft Store edition of imechen
=================================================================================

Each top-level directory holds the source tree of one library, as extracted
and patched by vcpkg. vcpkg-ports/ holds the vcpkg recipes (portfile.cmake and
patches) that built them, and vcpkg-triplets/ the build configuration.

To rebuild ffmpeg.exe on Windows with Visual Studio 2022:

  git clone https://github.com/microsoft/vcpkg
  git -C vcpkg checkout $vcpkg_ref
  vcpkg\\bootstrap-vcpkg.bat
  vcpkg\\vcpkg.exe install --overlay-triplets=vcpkg-triplets "ffmpeg[$features]:$triplet"

The result is vcpkg\\installed\\$triplet\\tools\\ffmpeg\\ffmpeg.exe. The same
script is scripts/build-ffmpeg-windows.sh in https://github.com/manomekun/imechen.
EOF

tar -czf "$out/ffmpeg-source.tar.gz" -C "$src" .
ls -l "$out" "$out/licenses"
