#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
BIN="$ROOT/bin/ssh-config-build"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

fail() {
  printf 'not ok - %s\n' "$*" >&2
  exit 1
}

pass() {
  printf 'ok - %s\n' "$*"
}

mkdir -p "$TMP_DIR/fragments/shared"
cat > "$TMP_DIR/fragments/10-base.conf" <<'EOF'
Host *
    ServerAliveInterval 30
Include shared/common.conf
EOF

cat > "$TMP_DIR/fragments/shared/common.conf" <<'EOF'
    IdentitiesOnly yes
EOF

cat > "$TMP_DIR/fragments/20-work.conf" <<'EOF'
Host work-*
    User deploy
EOF

"$BIN" --fragments "$TMP_DIR/fragments" > "$TMP_DIR/out.conf"
grep -q 'ServerAliveInterval 30' "$TMP_DIR/out.conf" || fail "base fragment missing"
grep -q 'IdentitiesOnly yes' "$TMP_DIR/out.conf" || fail "include missing"
grep -q 'Host work-\*' "$TMP_DIR/out.conf" || fail "work fragment missing"
first=$(grep -n 'ServerAliveInterval 30' "$TMP_DIR/out.conf" | cut -d: -f1)
second=$(grep -n 'Host work-\*' "$TMP_DIR/out.conf" | cut -d: -f1)
(( first < second )) || fail "fragment order is wrong"
pass "merge order and include expansion"

mapfile -t listed < <("$BIN" --fragments "$TMP_DIR/fragments" --list)
[[ ${#listed[@]} -eq 2 ]] || fail "list count"
[[ ${listed[0]} == *10-base.conf ]] || fail "list first entry"
[[ ${listed[1]} == *20-work.conf ]] || fail "list second entry"
pass "list mode"

cat > "$TMP_DIR/fragments/30-dup.conf" <<'EOF'
Host *
    User duplicate
EOF

if "$BIN" --fragments "$TMP_DIR/fragments" --strict >/dev/null 2>"$TMP_DIR/strict.err"; then
  fail "strict mode accepted duplicate Host patterns"
fi
grep -q 'duplicate Host pattern' "$TMP_DIR/strict.err" || fail "strict error message"
pass "strict duplicate detection"

mkdir -p "$TMP_DIR/broken"
printf 'Include missing.conf\n' > "$TMP_DIR/broken/10-broken.conf"
if "$BIN" --fragments "$TMP_DIR/broken" >/dev/null 2>&1; then
  fail "missing include accepted"
fi
pass "missing include error"

printf 'all tests passed\n'
