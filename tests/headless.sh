#!/bin/bash
# Runs every suite that needs no screen, side by side: tests/headless.sh
# GODOT names another program. A script error ends a suite before it can say how it went and leaves
# Godot open, so each one has a time limit, and an error counts as a failure.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
LIMIT=${LIMIT:-120}
# A suite that needs neither a screen nor a folder says so with the command at its top.
SUITES=($(grep -lE '^## .*godot --headless .*-s tests/[a-z_]+\.gd$' tests/*.gd | sed 's|.*/||; s|\.gd$||'))
# Whoever counts its checks like these suites has to be one of them, or it would never run on GitHub.
for file in $(grep -l 'checks, %d failures' tests/*.gd); do
	name=$(basename "$file" .gd)
	if [[ " ${SUITES[*]-} " != *" $name "* ]]; then
		echo "FAIL $file needs a line that ends with: godot --headless --path . -s $file"
		exit 1
	fi
done
if [ -z "${SUITES[*]-}" ]; then
	echo "FAIL no suites found"
	exit 1
fi
# These lines belong to tests that hand in something broken on purpose.
EXPECTED='notes.cfg: the note for'
logs=$(mktemp -d "${TMPDIR:-/tmp}/inlane-headless.XXXXXX")
trap 'rm -rf "$logs"' EXIT

limited() { # seconds, then the command. macOS has no timeout of its own.
	perl -e 'alarm shift; exec @ARGV or die "$ARGV[0]: $!\n"' "$@"
}

if ! limited "$LIMIT" "$GODOT" --headless --path . --import >"$logs/import" 2>&1 || grep -qE "SCRIPT ERROR|Parse Error" "$logs/import"; then
	tail -n 60 "$logs/import"
	echo "FAIL the project does not load"
	exit 1
fi
for suite in "${SUITES[@]}"; do
	(limited "$LIMIT" "$GODOT" --headless --path . -s "tests/$suite.gd" >"$logs/$suite" 2>&1; echo $? >"$logs/$suite.code") &
done
wait
failed=0
for suite in "${SUITES[@]}"; do
	code=$(cat "$logs/$suite.code")
	result=$(grep -E "^[0-9]+ checks, 0 failures$" "$logs/$suite" || true)
	if [ "$code" = 0 ] && [ -n "$result" ] && ! grep -v "$EXPECTED" "$logs/$suite" | grep -qE "^FAIL|SCRIPT ERROR"; then
		echo "ok   $suite: $result"
	else
		failed=1
		echo "FAIL $suite: exit code $code, ${result:-no result}"
		tail -n 60 "$logs/$suite"
	fi
done
exit $failed
