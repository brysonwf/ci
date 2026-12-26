#!/bin/bash
# Tests for the scripts in ../scripts, in throwaway git repos. usage: bash tests/run.sh
set -uo pipefail
S=$(cd "$(dirname "$0")/../scripts" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
zeros=0000000000000000000000000000000000000000
empty=$(git hash-object -t tree /dev/null)
fails=0
is() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: got '$2', want '$3'"; fails=$((fails + 1)); fi; }
g() { git -c user.name=t -c user.email=t@example.com -c core.autocrlf=false -c commit.gpgsign=false "$@"; }
save() { echo "$2" > "$1"; g add "$1"; g commit -qm "$1"; }
base() { env PR_BASE="$1" BEFORE="$2" REF_NAME="$3" DEFAULT_BRANCH=main bash "$S/base-commit.sh"; }
pd() { PERSONAL_PATTERNS='' bash "$S/personal-data.sh" "$1" >/dev/null 2>&1; echo $?; }
fsz() { node "$S/filesize.mjs" "$1" >/dev/null 2>&1; echo $?; }

g init -q -b main "$T/r" && cd "$T/r" || exit 1
save a.txt one; c1=$(git rev-parse HEAD)
is "one commit, no before" "$(base '' '' main)" "$empty"
is "first push of main" "$(base '' $zeros main)" "$empty"
save b.txt two; c2=$(git rev-parse HEAD)
git update-ref refs/remotes/origin/main HEAD
is "ordinary push" "$(base '' "$c1" main)" "$c1"
is "main, before is gone" "$(base '' 1234567890123456789012345678901234567890 main)" "$c1"
is "pull request" "$(base "$c1" '' 5/merge)" "$c1"
g switch -qc feature
save c.txt "write to someone@mail""host.test"
save d.txt clean
is "new branch, two commits" "$(base '' $zeros feature)" "$c2"
is "personal data in its first commit is found" "$(pd "$(base '' $zeros feature)")" 1
is "clean range passes" "$(pd HEAD~1)" 0
is "personal-data: bad base fails" "$(pd nosuch)" 2
is "filesize: clean range passes" "$(fsz "$c2")" 0
is "filesize: bad base fails" "$(fsz nosuch)" 2
for i in $(seq 401); do echo "// $i"; done > big.js; g add big.js; g commit -qm big
is "filesize: 401 new lines fail" "$(fsz HEAD~1)" 1
g switch -q --orphan lone && save e.txt x
is "branch unrelated to main" "$(base '' $zeros lone)" "$empty"
echo "$fails failure(s)"
[ "$fails" -eq 0 ]
