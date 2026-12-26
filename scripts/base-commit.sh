#!/bin/bash
# Prints the commit that filesize.mjs and personal-data.sh compare HEAD with, so every commit of a push is checked.
# environment: PR_BASE (pull request base), BEFORE (tip before the push; zeros = new branch), REF_NAME, DEFAULT_BRANCH
set -uo pipefail
before=${PR_BASE:-${BEFORE:-}}
default=${DEFAULT_BRANCH:-main}
empty_tree=$(git hash-object -t tree /dev/null)

if [ -n "$before" ] && git cat-file -e "$before^{commit}" 2>/dev/null; then echo "$before"; exit 0; fi
# another branch, new or force-pushed: everything since it left the default branch
if [ "${REF_NAME:-}" != "$default" ]; then
	git merge-base HEAD "origin/$default" 2>/dev/null && exit 0
fi
# first push of the default branch: every file is new
if [[ $before =~ ^0+$ ]]; then echo "$empty_tree"; exit 0; fi
# --verify: without it a failing rev-parse still prints "HEAD~1"
git rev-parse --verify -q HEAD~1 || echo "$empty_tree"
