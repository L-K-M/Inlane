#!/bin/bash
# Builds the Windows version and prints the path of the folder to install.
# ffmpeg reads the still pictures out of PinballX's videos. It is LGPL and its
# licence travels with it.
set -euo pipefail
cd "$(dirname "$0")/.."
# Upstream deletes daily builds after two weeks and keeps the last one of each month for two
# years. Only pin one of those, and take the checksum from the release page.
RELEASE=autobuild-2026-11-30-12-45
NAME=ffmpeg-n9.1-7-gb19b76de55-win64-lgpl-shared-9.1
SHA=${FFMPEG_SHA256:-6a8af335105d39a89a4314b03d913e5e2d37a54301ba3c88e9d4a02b04fdced7}
mkdir -p build/windows build/ffmpeg
zip="build/ffmpeg/$NAME.zip"
if [ ! -f "$zip" ]; then
	url="https://github.com/BtbN/FFmpeg-Builds/releases/download/$RELEASE/$NAME.zip"
	if ! curl -sfL --retry 3 -o "$zip.part" "$url"; then
		echo "Could not download $url" >&2
		echo "If the release is gone, pin a newer one from the end of a month in tools/build.sh." >&2
		exit 1
	fi
	mv "$zip.part" "$zip"
fi
echo "$SHA  $zip" | shasum -a 256 -c - >&2
rm -rf build/windows && mkdir -p build/windows/ffmpeg
unzip -q -j "$zip" "$NAME/bin/ffmpeg.exe" "$NAME/bin/*.dll" "$NAME/LICENSE.txt" -d build/windows/ffmpeg
x86_64-w64-mingw32-g++ -std=c++17 -Wall -Wextra -O2 -static -s -municode native/runner.cpp -o build/windows/InlaneRunner.exe -lgdi32 -lwinmm
# Godot exports a project with broken scripts and does not say so with its exit code.
check_godot() {
	local log=build/godot.log
	if ! godot --headless --path . "$@" >"$log" 2>&1 || grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log"; then
		tail -n 80 "$log" >&2
		return 1
	fi
}
check_godot --import
check_godot --export-release Windows build/windows/Inlane.exe
if [ ! -s build/windows/Inlane.exe ] || [ ! -s build/windows/Inlane.pck ]; then
	echo "Godot did not export Inlane.exe and Inlane.pck." >&2
	exit 1
fi
cat fonts/OFL.txt fonts/BigShoulders-OFL.txt > build/windows/font-license.txt
echo "$PWD/build/windows"
