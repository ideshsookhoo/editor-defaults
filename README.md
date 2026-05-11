# editor-defaults

Editor defaults for indentation and whitespace, with explicit per-language overrides. The repository keeps a small EditorConfig baseline, a JSON profile, and shell helpers for checking a workstation before editing RPC endpoint fixtures.

## Quick start

```bash
git clone https://github.com/ideshsookhoo/editor-defaults.git
cd editor-defaults
bin/editor-defaults.sh check
```

Expected output:

```text
editor defaults: ok
config: config/editor-defaults.json
editorconfig: .editorconfig
languages: json, make, markdown, shell, toml, yaml
```

## How it works

`config/editor-defaults.json` is the source profile. It defines default whitespace rules and language-specific exceptions for shell, JSON, TOML, YAML, Markdown, and Makefiles. `.editorconfig` is the editor-facing projection of the same policy.

`bin/editor-defaults.sh` contains the CLI and small helper functions used by tests. The checker validates the JSON document with the Python standard library, then verifies that the EditorConfig baseline contains the expected root and language sections.

The profile is intentionally static. It is a reviewable policy file rather than a generator that rewrites editor settings behind your back.

## Commands

| Command | Purpose |
| --- | --- |
| `bin/editor-defaults.sh check` | Validate the JSON profile and EditorConfig baseline. |
| `bin/editor-defaults.sh print` | Print a compact summary of configured languages. |
| `bin/editor-defaults.sh install [path]` | Copy the baseline EditorConfig to a new path. |

`install` never overwrites an existing file. It prints a short message and exits successfully when the target is already present.

## Configuration

Set `EDITOR_DEFAULTS_CONFIG` to validate a different profile:

```bash
EDITOR_DEFAULTS_CONFIG=/tmp/editor-defaults.json bin/editor-defaults.sh check
```

The JSON file must contain `version`, `defaults`, and `languages`. The optional `overrides` array supports repository-specific globs such as `*.rpc.json` and `endpoints/*.json`.

Exit codes:

| Code | Meaning |
| --- | --- |
| `0` | Check passed or install kept an existing target. |
| `1` | Missing file, invalid JSON, or missing baseline section. |
| `2` | Unknown command or missing install argument. |

## Sample output

```text
$ bin/editor-defaults.sh print
default indent: 2 spaces
trim trailing whitespace: true
json: indent 2, final newline
shell: indent 2, switch-case indent
markdown: trim trailing whitespace false
```

## Project layout

```text
.editorconfig                  shared editor baseline
config/editor-defaults.json    policy profile
docs/editor-defaults.toml      annotated TOML reference
bin/editor-defaults.sh         command entry point
tests/test_editor_defaults.sh  regression checks
```

## Development and tests

```bash
bash -n bin/editor-defaults.sh tests/test_editor_defaults.sh
shellcheck -S error bin/editor-defaults.sh tests/test_editor_defaults.sh
tests/test_editor_defaults.sh
```

The test script uses only Bash and the Python standard library. It creates temporary files under `mktemp -d` and removes them on exit.

## Limitations and license

The checker validates structure, not editor-specific interpretation. It does not install plugins or modify global editor settings. See `LICENSE` for the MIT terms.
