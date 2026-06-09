#!/usr/bin/env bash
# shellcheck shell=bash
set -euo pipefail

repo_root() {
  local script_dir
  script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  printf '%s\n' "$(cd "${script_dir}/.." && pwd)"
}

config_path() {
  printf '%s\n' "${EDITOR_DEFAULTS_CONFIG:-$(repo_root)/config/editor-defaults.json}"
}

editorconfig_path() {
  printf '%s\n' "${EDITOR_DEFAULTS_EDITORCONFIG:-$(repo_root)/.editorconfig}"
}

require_file() {
  local path="$1"
  local label="$2"
  if [[ ! -f "$path" ]]; then
    printf 'missing %s: %s\n' "$label" "$path" >&2
    return 1
  fi
}

validate_json() {
  local path="$1"
  python3 - "$path" <<'PY'
import json
import sys

path = sys.argv[1]
try:
    with open(path, 'r', encoding='utf-8') as handle:
        data = json.load(handle)
except (OSError, json.JSONDecodeError) as exc:
    print('invalid json: %s' % exc, file=sys.stderr)
    raise SystemExit(1)

for key in ('version', 'defaults', 'languages'):
    if key not in data:
        print('missing json key: %s' % key, file=sys.stderr)
        raise SystemExit(1)

if not isinstance(data['languages'], dict) or not data['languages']:
    print('languages must be a non-empty object', file=sys.stderr)
    raise SystemExit(1)
PY
}

validate_editorconfig() {
  local path="$1"
  require_file "$path" "editorconfig" || return 1
  grep -q '^root = true$' "$path" || {
    printf 'missing root directive: %s\n' "$path" >&2
    return 1
  }
  grep -Fq '[*.{sh,bash}]' "$path" || {
    printf 'missing shell section: %s\n' "$path" >&2
    return 1
  }
  grep -Fq '[Makefile]' "$path" || {
    printf 'missing make section: %s\n' "$path" >&2
    return 1
  }
}

print_summary() {
  local config
  config="$(config_path)"
  require_file "$config" "config" || return 1
  python3 - "$config" <<'PY'
import json
import sys

with open(sys.argv[1], 'r', encoding='utf-8') as handle:
    data = json.load(handle)

defaults = data.get('defaults', {})
print('default indent: %s spaces' % defaults.get('indent_size', '?'))
print('trim trailing whitespace: %s' % str(defaults.get('trim_trailing_whitespace', False)).lower())
for name in sorted(data.get('languages', {})):
    lang = data['languages'][name]
    details = ['indent %s' % lang.get('indent_size', defaults.get('indent_size', '?'))]
    if 'switch_case_indent' in lang:
        details.append('switch-case indent')
    if lang.get('trim_trailing_whitespace') is False:
        details.append('trim trailing whitespace false')
    print('%s: %s' % (name, ', '.join(details)))
PY
}

check_all() {
  local config editorconfig
  config="$(config_path)"
  editorconfig="$(editorconfig_path)"
  require_file "$config" "config" || return 1
  require_file "$editorconfig" "editorconfig" || return 1
  validate_json "$config" || return 1
  validate_editorconfig "$editorconfig" || return 1
  printf 'editor defaults: ok\n'
  printf 'config: %s\n' "$config"
  printf 'editorconfig: %s\n' "$editorconfig"
  printf 'languages: json, make, markdown, shell, toml, yaml\n'
}

usage() {
  cat <<'EOF'
usage: editor-defaults.sh <command> [path]

commands:
  check              validate config and editorconfig
  print              print configured language defaults
  install [path]     copy baseline editorconfig when target is absent
EOF
}

cmd_install() {
  local target="${1:-}"
  if [[ -z "$target" ]]; then
    usage >&2
    return 2
  fi
  local source_path
  source_path="$(editorconfig_path)"
  require_file "$source_path" "editorconfig" || return 1
  if [[ -e "$target" ]]; then
    printf 'kept existing: %s\n' "$target"
    return 0
  fi
  cp "$source_path" "$target"
  printf 'installed: %s\n' "$target"
}

main() {
  local command="${1:-}"
  case "$command" in
    check)
      check_all
      ;;
    print)
      print_summary
      ;;
    install)
      shift
      cmd_install "${1:-}"
      ;;
    *)
      usage >&2
      return 2
      ;;
  esac
}

main "$@"
