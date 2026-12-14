#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
BIN="$ROOT/bin/ssh-config-build"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$TMP_DIR/fragments/shared/deep"
printf 'Include shared/outer.conf\n' > "$TMP_DIR/fragments/10-root.conf"
printf 'Include deep/inner.conf\n' > "$TMP_DIR/fragments/shared/outer.conf"
printf '    NestedValue yes\n' > "$TMP_DIR/fragments/shared/deep/inner.conf"

"$BIN" --fragments "$TMP_DIR/fragments" > "$TMP_DIR/out.conf"
grep -q 'NestedValue yes' "$TMP_DIR/out.conf"
printf 'nested include test passed\n'
