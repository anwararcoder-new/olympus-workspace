#!/usr/bin/env bash
# Create workspace/problems/<slug>/ with an isolated clone pinned at <sha>, the template files and a random test hash.
#   bash scripts/new_problem.sh <slug> <github-url> <full-sha>
set -euo pipefail
[ $# -eq 3 ] || { echo "usage: $0 <slug> <github-url> <full-sha>" >&2; exit 2; }
SLUG="$1"; URL="$2"; SHA="$3"
case "$SHA" in *[!0-9a-f]* | "") echo "sha must be a full lowercase hex commit" >&2; exit 2 ;; esac
[ ${#SHA} -eq 40 ] || { echo "sha must be the full 40-char commit" >&2; exit 2; }
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
P="$KIT/workspace/problems/$SLUG"
[ ! -e "$P" ] || { echo "$P already exists" >&2; exit 1; }
mkdir -p "$P/site"
git clone --quiet "$URL" "$P/repo"
git -C "$P/repo" checkout --quiet --detach "$SHA"
[ "$(git -C "$P/repo" rev-parse HEAD)" = "$SHA" ] || { echo "checkout mismatch" >&2; exit 1; }
printf '%s\n' "$SHA" > "$P/Base Commit.txt"
printf '%s\n' "$URL" > "$P/Repo.txt"
cp "$KIT/templates/problem/LEDGER.md" "$KIT/templates/problem/Title.txt" "$KIT/templates/problem/Category.txt" "$P/"
: > "$P/meta.md"
HASH="$(openssl rand -hex 3 2>/dev/null || python3 -c 'import secrets;print(secrets.token_hex(3))')"
printf '%s\n' "$HASH" > "$P/TEST_HASH"
mkdir -p "$P/repo/.olympus-owners"
: > "$P/repo/.olympus-owners/test.paths"; : > "$P/repo/.olympus-owners/solution.paths"
printf '.olympus-owners/\n' >> "$P/repo/.git/info/exclude"
# local authoring identity only inside this clone
git -C "$P/repo" config user.name "author"; git -C "$P/repo" config user.email "author@localhost"
echo "created $P"
echo "test hash: $HASH   (use it in every new test file or directory name)"
