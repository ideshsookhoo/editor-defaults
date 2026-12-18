#!/usr/bin/env bash
# shellcheck shell=bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT
missing="$tmpdir/missing.json"

if EDITOR_DEFAULTS_CONFIG="$missing" "$root/bin/editor-defaults.sh" check >/dev/null 2>&1; then
  printf 'expected missing config to fail\n' >&2
  exit 1
fi

printf 'missing config check passed\n'
