#!/bin/bash
# Builds the Windows version and prints the path of the folder to install.
# ffmpeg reads the still pictures out of PinballX's videos. It is LGPL and its
# licence travels with it.
set -euo pipefail
cd "$(dirname "$0")/.."
RELEASE=autobuild-2026-12-24-14-01
NAME=ffmpeg-n9.1-58-gdc3fa0e87b-win64-lgpl-shared-9.1
SHA=${FFMPEG_SHA256:-ef7f4a6d1a268cdff484d0d92d44746401b04aa2bfa6d3da08fd56f84417b9e5}
mkdir -p build/windows build/ffmpeg
zip="build/ffmpeg/$NAME.zip"
if [ ! -f "$zip" ]; then
	curl -sfL -o "$zip.part" "https://github.com/BtbN/FFmpeg-Builds/releases/download/$RELEASE/$NAME.zip"
	mv "$zip.part" "$zip"
fi
echo "$SHA  $zip" | shasum -a 256 -c - >&2
rm -rf build/windows && mkdir -p build/windows/ffmpeg
unzip -q -j "$zip" "$NAME/bin/ffmpeg.exe" "$NAME/bin/*.dll" "$NAME/LICENSE.txt" -d build/windows/ffmpeg
x86_64-w64-mingw32-g++ -std=c++17 -Wall -Wextra -O2 -static -s -municode native/runner.cpp -o build/windows/InlaneRunner.exe -lgdi32 -lwinmm
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release Windows build/windows/Inlane.exe 2>&1 | grep -iE "error" | grep -v "debugger" >&2 || true
[ -s build/windows/Inlane.exe ] && [ -s build/windows/Inlane.pck ]
cat fonts/OFL.txt fonts/BigShoulders-OFL.txt > build/windows/font-license.txt
echo "$PWD/build/windows"
