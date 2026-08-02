#!/usr/bin/env bash

# Helpers shared by bin/gpu-status and the smoke test.

gpu_sysfs_root() {
  printf '%s\n' "${GPU_SYSFS_ROOT:-/sys/class/drm}"
}

gpu_find_device() {
  local root card
  root=$(gpu_sysfs_root)
  for card in "$root"/card*/device; do
    if [ -f "$card/mem_info_vram_total" ]; then
      printf '%s\n' "$card"
      return 0
    fi
  done
  return 1
}

gpu_read_file() {
  local file=$1
  [ -r "$file" ] || return 1
  cat "$file"
}

gpu_read_total_bytes() {
  gpu_read_file "$1/mem_info_vram_total"
}

gpu_read_used_bytes() {
  gpu_read_file "$1/mem_info_vram_used"
}

gpu_read_temp_millideg() {
  local device=$1 hwmon
  for hwmon in "$device"/hwmon/hwmon*/temp1_input; do
    if [ -r "$hwmon" ]; then
      cat "$hwmon"
      return 0
    fi
  done
  return 1
}

gpu_percent() {
  local used=$1 total=$2
  if [ "$total" -le 0 ]; then
    printf '0\n'
    return 0
  fi
  printf '%s\n' "$(( used * 100 / total ))"
}

gpu_level_for() {
  local value=$1 warn=$2 crit=$3
  if [ "$value" -ge "$crit" ]; then
    printf 'crit\n'
  elif [ "$value" -ge "$warn" ]; then
    printf 'warn\n'
  else
    printf 'ok\n'
  fi
}

gpu_worst_level() {
  local left=$1 right=$2
  if [ "$left" = "crit" ] || [ "$right" = "crit" ]; then
    printf 'crit\n'
  elif [ "$left" = "warn" ] || [ "$right" = "warn" ]; then
    printf 'warn\n'
  else
    printf 'ok\n'
  fi
}

gpu_config_get() {
  local key=$1 default=$2 file=$3 name value
  if [ -f "$file" ]; then
    while IFS=: read -r name value; do
      name=$(printf '%s' "$name" | tr -d '[:space:]')
      [ "$name" = "$key" ] || continue
      value=$(printf '%s' "$value" | sed 's/#.*//; s/^[[:space:]]*//; s/[[:space:]]*$//')
      if [ -n "$value" ]; then
        printf '%s\n' "$value"
        return 0
      fi
    done < "$file"
  fi
  printf '%s\n' "$default"
}

gpu_is_uint() {
  case $1 in
    ''|*[!0-9]*) return 1 ;;
    *) return 0 ;;
  esac
}
