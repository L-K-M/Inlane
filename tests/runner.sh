#!/bin/bash
# Runs tests/runner.ps1 on the cabinet: every way a game can start, end or hang, with a small stand-in game.
# It needs no screen, so Inlane may stay open meanwhile. Takes about a minute.
#
# The cabinet needs an SSH server. Say how to reach it in the environment or in tests/cabinet.env, which stays
# out of Git:
#   CABINET=user@host
#   CABINET_SSH="-i $HOME/.ssh/key"      more options for ssh and scp, if they are needed
set -euo pipefail
cd "$(dirname "$0")/.."
[ ! -f tests/cabinet.env ] || . tests/cabinet.env
: "${CABINET:?set it to user@host of the cabinet, see the top of tests/runner.sh}"
read -ra options <<<"-o BatchMode=yes -o ConnectTimeout=6 ${CABINET_SSH:-}"
D=C:/ProgramData/inlane-test

remote() {
	local script
	script=$(printf '$ProgressPreference="SilentlyContinue"\n'; cat)
	/usr/bin/ssh -n "${options[@]}" "$CABINET" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $(printf '%s' "$script" | iconv -t UTF-16LE | base64 | tr -d '\n')"
}

mkdir -p build
x86_64-w64-mingw32-g++ -std=c++17 -Wall -Wextra -O2 -static -s -municode native/runner.cpp -o build/InlaneRunner.exe -lgdi32 -lwinmm
x86_64-w64-mingw32-g++ -std=c++17 -Wall -O2 -static -s -municode tests/fake_game.cpp -o build/fake_game.exe
remote <<<"\$null=New-Item -ItemType Directory -Force $D"
/usr/bin/scp -q "${options[@]}" build/InlaneRunner.exe build/fake_game.exe tests/runner.ps1 "$CABINET:$D/"
remote <<PS
& $D/runner.ps1 -Dir $D
Get-Process il_* -EA SilentlyContinue | % { "still running: \$(\$_.Name)" }
Remove-Item $D -Recurse -Force
PS
