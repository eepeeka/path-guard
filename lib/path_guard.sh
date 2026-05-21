#!/usr/bin/env bash
# shellcheck shell=bash

pg_config_string() {
  local key=$1 default=$2 value
  if [[ -z ${CONFIG_FILE:-} || ! -f $CONFIG_FILE ]]; then
    printf '%s\n' "$default"
    return 0
  fi
  value=$(awk -F'"' -v key="$key" '$2 == key { print $4; exit }' "$CONFIG_FILE")
  printf '%s\n' "${value:-$default}"
}

pg_config_bool() {
  local key=$1 default=$2 value
  if [[ -z ${CONFIG_FILE:-} || ! -f $CONFIG_FILE ]]; then
    [[ $default == true ]]
    return
  fi
  value=$(awk -F'"' -v key="$key" '$2 == key { print $3; exit }' "$CONFIG_FILE")
  case $value in
    *true*) return 0 ;;
    *false*) return 1 ;;
    *) [[ $default == true ]] ;;
  esac
}

pg_expand_tilde() {
  local path=$1
  case $path in
    '~') printf '%s\n' "$HOME" ;;
    '~/'*) printf '%s/%s\n' "$HOME" "${path:2}" ;;
    *) printf '%s\n' "$path" ;;
  esac
}

pg_dedupe_path() {
  local input=$1 seg out=''
  local -A seen=()
  local IFS=:
  for seg in $input; do
    [[ -z $seg ]] && continue
    [[ -n ${seen[$seg]+x} ]] && continue
    seen[$seg]=1
    out=${out:+$out:}$seg
  done
  printf '%s\n' "$out"
}

pg_duplicate_entries() {
  local input=$1 seg
  local -A seen=() reported=()
  local IFS=:
  for seg in $input; do
    [[ -z $seg ]] && continue
    if [[ -n ${seen[$seg]+x} ]]; then
      if [[ -z ${reported[$seg]+x} ]]; then
        printf '%s\n' "$seg"
        reported[$seg]=1
      fi
    else
      seen[$seg]=1
    fi
  done
}

pg_missing_dirs() {
  local input=$1 seg
  local IFS=:
  for seg in $input; do
    [[ -z $seg ]] && continue
    [[ $seg == *'$'* ]] && continue
    [[ -d $seg ]] || printf '%s\n' "$seg"
  done
}

pg_read_block() {
  local file=$1 begin=$2 end=$3
  [[ -f $file ]] || return 1
  awk -v begin="$begin" -v end="$end" '
    $0 == begin { inside=1; next }
    $0 == end { inside=0; next }
    inside { print }
  ' "$file"
}

pg_extract_path_line() {
  awk -F'"' '/^[[:space:]]*export[[:space:]]+PATH=/ { print $2; exit }'
}

pg_render_block() {
  local begin=$1 end=$2 pathlist=$3
  printf '%s\n' "$begin"
  printf 'export PATH="%s"\n' "$pathlist"
  printf '%s\n' "$end"
}

pg_write_block() {
  local file=$1 begin=$2 end=$3 pathlist=$4 tmp dir
  dir=$(dirname -- "$file")
  [[ -d $dir ]] || { printf 'missing directory: %s\n' "$dir" >&2; return 1; }
  tmp=$(mktemp "$dir/.path-guard.XXXXXX") || return 1
  if [[ -f $file ]]; then
    awk -v begin="$begin" -v end="$end" '
      $0 == begin { skip=1; next }
      $0 == end { skip=0; next }
      !skip { print }
    ' "$file" > "$tmp"
  fi
  {
    if [[ -s $tmp ]]; then
      cat "$tmp"
    fi
    pg_render_block "$begin" "$end" "$pathlist"
  } > "$file"
  rm -f "$tmp"
}
