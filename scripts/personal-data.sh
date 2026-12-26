#!/bin/bash
# Personal data in the lines a push or pull request ADDS: e-mail addresses (GitHub no-reply, example.com and
# noreply@anthropic.com allowed; systemd template units like name@instance.service are not addresses), North
# American phone numbers (555 numbers allowed), and the caller's own patterns (one regular expression per line in the
# PERSONAL_PATTERNS secret: names, addresses, host names; never in this repo).
# usage: personal-data.sh <base commit>
set -uo pipefail
base=$1
if ! diff=$(git diff --unified=0 --no-color "$base" HEAD -- . ':(exclude)*.lock' ':(exclude)package-lock.json'); then
	echo "::error::personal-data: git diff against \"$base\" failed, nothing was checked"
	exit 2
fi
added=$(printf '%s\n' "$diff" | grep -E '^\+' | grep -vE '^\+\+\+ ' | sed 's/^+//' || true)
hits=0
report() { echo "::error::personal data ($1): $(echo "$2" | head -3 | cut -c1-160)"; hits=$((hits + 1)); }
emails=$(echo "$added" | grep -oiE '[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}' \
	| grep -viE '\.(service|socket|target|timer|mount|path|slice|device)$' \
	| grep -viE '@users\.noreply\.github\.com$|@example\.(com|org)$|^noreply@anthropic\.com$|^git@github\.com$' || true)
[ -n "$emails" ] && report "e-mail" "$emails"
phones=$(echo "$added" | grep -oE '(\+?1[ .-]?)?\(?[2-9][0-9]{2}\)?[ .-]?[2-9][0-9]{2}[ .-][0-9]{4}\b' \
	| grep -vE '555[ .-]?[0-9]{4}$' || true)
[ -n "$phones" ] && report "phone" "$phones"
if [ -n "${PERSONAL_PATTERNS:-}" ]; then
	while IFS= read -r p; do
		[ -z "$p" ] && continue
		m=$(echo "$added" | grep -oiE -- "$p" || true)
		[ -n "$m" ] && report "listed pattern" "$m"
	done <<< "$PERSONAL_PATTERNS"
fi
echo "personal-data: $(echo "$added" | grep -c . || true) added line(s) checked, $hits finding(s)"
[ "$hits" -eq 0 ]
