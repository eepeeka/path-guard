# path-guard

Keep PATH entries unique and visible. `path-guard` reads the PATH from a profile block or the current shell, removes repeated entries, and reports directories that no longer exist.

## Quick start

```sh
git clone https://github.com/eepeeka/path-guard.git
cd path-guard
./bin/path-guard --check
```

Sample run:

```text
$ ./bin/path-guard --check
duplicate  /usr/local/bin
missing    /opt/old-toolchain
exit       1
```

Install the managed block in your profile:

```sh
./bin/path-guard --write --profile "$HOME/.profile"
```

Then open a new shell or source the profile.

## What it does

- Splits PATH on `:`.
- Drops empty segments.
- Removes repeated directories while preserving first-seen order.
- Warns when a literal directory is missing.
- Skips `$PATH`, `${PATH}`, and other variable references when checking existence.
- Writes a marker-delimited block, so repeated runs replace rather than append.

The block looks like this:

```sh
# >>> path-guard >>>
export PATH="/usr/local/bin:/usr/bin:/bin"
# <<< path-guard <<<
```

## Commands

| Command | Behavior |
| --- | --- |
| `--check` | Report duplicates and missing directories. |
| `--write` | Deduplicate the current PATH into the profile block. |
| `--emit` | Print the managed block without touching a file. |
| `--profile FILE` | Target a profile other than `$HOME/.profile`. |
| `--config FILE` | Read marker and warning settings from JSON. |

Exit codes: `0` clean, `1` duplicates or missing directories, `2` usage or file error.

## Config

`config/path-guard.json`:

```json
{
  "warn_missing": true,
  "dedupe": true,
  "marker_begin": "# >>> path-guard >>>",
  "marker_end": "# <<< path-guard <<<"
}
```

Set `warn_missing` to `false` to keep only duplicate reporting. Marker strings must match the profile block exactly.

## Profile snippet

`snippets/profile.sh` shows the one-line install. The utility never downloads anything and does not edit files outside the requested profile path.

## Development

```sh
bash -n bin/path-guard lib/path_guard.sh tests/test_path_guard.sh
shellcheck -S error bin/path-guard lib/path_guard.sh tests/test_path_guard.sh
python3 -m json.tool config/path-guard.json >/dev/null
./tests/test_path_guard.sh
```

## Limits

PATH is treated as a literal list. Shell expansion is not evaluated, so entries like `$HOME/bin` are skipped for existence checks. The rewrite uses the current shell PATH, not a login shell PATH.
