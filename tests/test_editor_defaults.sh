#!/usr/bin/env bash
# shellcheck shell=bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT
failures=0

pass() {
  printf 'ok - %s\n' "$1"
}

fail() {
  printf 'not ok - %s\n' "$1" >&2
  failures=$((failures + 1))
}

assert_eq() {
  local actual="$1"
  local expected="$2"
  if [[ "$actual" == "$expected" ]]; then
    return 0
  fi
  printf 'expected: %s\nactual: %s\n' "$expected" "$actual" >&2
  return 1
}

assert_success() {
  local label="$1"
  shift
  if "$@"; then
    pass "$label"
  else
    fail "$label"
  fi
}

test_json_parses() {
  python3 - "$root/config/editor-defaults.json" <<'PY'
import json
import sys

with open(sys.argv[1], 'r', encoding='utf-8') as handle:
    data = json.load(handle)
assert data['version'] == 1
assert 'shell' in data['languages']
assert 'make' in data['languages']
PY
}

test_editorconfig_baseline() {
  grep -q '^root = true$' "$root/.editorconfig"
  grep -Fq '[*.{sh,bash}]' "$root/.editorconfig"
  grep -Fq '[Makefile]' "$root/.editorconfig"
}

test_cli_check() {
  "$root/bin/editor-defaults.sh" check >/dev/null
}

test_cli_print() {
  "$root/bin/editor-defaults.sh" print | grep -q '^default indent: 2 spaces$'
}

test_install_keeps_existing() {
  local target="$tmpdir/.editorconfig"
  printf 'root = true\n' > "$target"
  "$root/bin/editor-defaults.sh" install "$target" >/dev/null
  assert_eq "$(cat "$target")" 'root = true'
}

test_install_creates_file() {
  local target="$tmpdir/new-editorconfig"
  "$root/bin/editor-defaults.sh" install "$target" >/dev/null
  test -f "$target"
  grep -q '^root = true$' "$target"
}

assert_success "json parses" test_json_parses
assert_success "editorconfig baseline" test_editorconfig_baseline
assert_success "cli check" test_cli_check
assert_success "cli print" test_cli_print
assert_success "install keeps existing" test_install_keeps_existing
assert_success "install creates file" test_install_creates_file

if [[ "$failures" -ne 0 ]]; then
  printf '%d test(s) failed\n' "$failures" >&2
  exit 1
fi

printf 'all tests passed\n'
