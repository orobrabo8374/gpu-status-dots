#!/usr/bin/env bash
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

make_card() {
  local root=$1 total=$2 used=$3 temp=$4 dir
  dir="$root/card0/device"
  mkdir -p "$dir/hwmon/hwmon0"
  printf '%s\n' "$total" > "$dir/mem_info_vram_total"
  printf '%s\n' "$used" > "$dir/mem_info_vram_used"
  printf '%s\n' "$temp" > "$dir/hwmon/hwmon0/temp1_input"
}

cat > "$TMP/config.yml" <<'YAML'
memory_warn_percent: 85
memory_crit_percent: 95
temp_warn_c: 75
temp_crit_c: 85
YAML

cat > "$TMP/bad.yml" <<'YAML'
memory_warn_percent: many
YAML

make_card "$TMP/ok" 8589934592 5368709120 58000
output=$(GPU_SYSFS_ROOT="$TMP/ok" "$ROOT/bin/gpu-status" --config "$TMP/config.yml")
case $output in
  *"memory 5120 MiB / 8192 MiB (62%) temp 58 C [ok]"*) ;;
  *) fail "unexpected ok output: $output" ;;
esac

json=$(GPU_SYSFS_ROOT="$TMP/ok" "$ROOT/bin/gpu-status" --config "$TMP/config.yml" --json)
case $json in
  *'"level":"ok"'*) ;;
  *) fail "json output did not report ok: $json" ;;
esac
case $json in
  *'"temp_c":58'*) ;;
  *) fail "json output did not include temperature: $json" ;;
esac

make_card "$TMP/hot" 8589934592 8589934592 90000
set +e
GPU_SYSFS_ROOT="$TMP/hot" "$ROOT/bin/gpu-status" --config "$TMP/config.yml" >/dev/null
code=$?
set -e
[ "$code" -eq 2 ] || fail "expected critical exit code 2, got $code"

set +e
GPU_SYSFS_ROOT="$TMP/ok" "$ROOT/bin/gpu-status" --config "$TMP/bad.yml" >/dev/null 2>&1
bad_code=$?
set -e
[ "$bad_code" -eq 3 ] || fail "expected bad config exit code 3, got $bad_code"

printf 'all checks passed\n'
