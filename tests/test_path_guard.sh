#!/usr/bin/env bash
set -u

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source=../lib/path_guard.sh
. "$ROOT_DIR/lib/path_guard.sh"

failures=0
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

check_eq() {
  local label=$1 expected=$2 actual=$3
  if [[ $expected == "$actual" ]]; then
    printf 'ok - %s\n' "$label"
  else
    printf 'not ok - %s\n' "$label"
    printf '  expected: %s\n' "$expected"
    printf '  actual:   %s\n' "$actual"
    failures=$((failures + 1))
  fi
}

test_dedupe() {
  local actual
  actual=$(pg_dedupe_path "/a:/b:/a::/b:/c")
  check_eq "dedupe preserves first order" "/a:/b:/c" "$actual"
}

test_empty_path() {
  local actual
  actual=$(pg_dedupe_path "::/only::")
  check_eq "empty segments removed" "/only" "$actual"
}

test_duplicates() {
  local actual
  actual=$(pg_duplicate_entries "/dup:/keep:/dup:/dup")
  check_eq "duplicate entries reported once" "/dup" "$actual"
}

test_missing() {
  local actual
  mkdir -p "$tmpdir/present"
  actual=$(pg_missing_dirs "$tmpdir/present:$tmpdir/gone")
  check_eq "missing directory reported" "$tmpdir/gone" "$actual"
}

test_variable_skip() {
  local actual
  actual=$(pg_missing_dirs '$HOME/bin:/definitely/not/here')
  check_eq "variable entries skipped" "/definitely/not/here" "$actual"
}

test_write_block() {
  local profile="$tmpdir/profile" actual count
  pg_write_block "$profile" "# begin" "# end" "/a:/b"
  pg_write_block "$profile" "# begin" "# end" "/a:/b"
  actual=$(pg_read_block "$profile" "# begin" "# end")
  check_eq "managed block written once" 'export PATH="/a:/b"' "$actual"
  count=$(grep -c '^# begin$' "$profile")
  check_eq "begin marker count" "1" "$count"
}

test_dedupe
test_empty_path
test_duplicates
test_missing
test_variable_skip
test_write_block

if [[ $failures -ne 0 ]]; then
  printf '%s test(s) failed\n' "$failures" >&2
  exit 1
fi
printf 'all tests passed\n'
