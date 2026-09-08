# gpu-status-dots

A small bash status check for GPUs exposed through Linux sysfs. It reads VRAM usage and the first hwmon temperature, compares both against thresholds from a YAML config, and prints one line you can use in prompts, scripts, or a git hook.

## Quick start

```sh
git clone https://github.com/orobrabo8374/gpu-status-dots.git
cd gpu-status-dots
./bin/gpu-status
```

Example output on a card at 62 percent memory and 58 C:

```text
GPU 0 memory 5120 MiB / 8192 MiB (62%) temp 58 C [ok]
```

Use a different config or ask for JSON:

```sh
./bin/gpu-status --config ./config/gpu-status.yml
./bin/gpu-status --json
```

## How it works

The entry point sources `lib/gpu_sysfs.sh` and looks for the first DRM card with `mem_info_vram_total`. That keeps the script useful on AMD cards that expose memory counters under `/sys/class/drm/card*/device`.

Temperature comes from the first `hwmon/hwmon*/temp1_input` below the same device. Values are millidegrees Celsius in sysfs, so the script divides by 1000 before comparing.

Set `GPU_SYSFS_ROOT` to point at a fake tree for testing or for a container that mounts sysfs somewhere else.

## Configuration

The default file is `config/gpu-status.yml`:

```yaml
memory_warn_percent: 85
memory_crit_percent: 95
temp_warn_c: 75
temp_crit_c: 85
```

Missing keys fall back to those defaults. Values must be whole numbers; invalid values exit with code 3 and a short message on stderr.

## Output and exit codes

Text mode prints one line. JSON mode prints one object with memory in MiB, percent, temperature, and the overall level.

- `0` means both checks are below the warn thresholds.
- `1` means at least one warn threshold was reached.
- `2` means at least one critical threshold was reached.
- `3` means no GPU was found or the config was invalid.

`--quiet` hides the line when the level is `ok`. The exit code still reflects the level, which makes the command easy to use in scripts.

## Project layout

- `bin/gpu-status` parses flags and prints the report.
- `lib/gpu_sysfs.sh` contains the sysfs readers and threshold helpers.
- `config/gpu-status.yml` holds the default thresholds.
- `tests/run.sh` builds a fake sysfs tree and checks text and JSON output.
- `hooks/pre-commit` is optional; it blocks a commit only when the level is critical.

## Development and tests

Run the test script from the repository root:

```sh
./tests/run.sh
```

The tests do not need a real GPU. They create a temporary card directory, write the sysfs values as plain files, and call the entry point with `GPU_SYSFS_ROOT` set.

## Limitations and license

The script only reads values that the kernel already exposes. It does not load drivers, poll in the background, or handle multiple GPUs beyond the first matching card. NVIDIA proprietary drivers often do not provide these files.

Released under the MIT license. See `LICENSE`.
