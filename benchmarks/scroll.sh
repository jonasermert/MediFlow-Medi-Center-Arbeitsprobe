#!/usr/bin/env bash
# Run from app/ on the Linux CI host, inside one Xvfb session.
set -euo pipefail
root=$(git rev-parse --show-toplevel)
baseline=91b04b387af4a506e703f015848ff509540b7eee
current="$root/app"
results="$current/build/bench"
mkdir -p "$results"

profile_directory() {
  local project=$1 label=$2
  echo "Profiling $label"
  (
    cd "$project"
    flutter drive --profile -d linux --dart-define=BENCH_PHONE=true \
      --driver=test_driver/bench.dart --target=integration_test/scroll_test.dart
    cp build/bench/scroll.json "$results/scroll-$label.json"
  )
  jq -r --arg label "$label" \
    '"| \($label) | \(.frame_count) | \(.average_frame_build_time_millis) | \(.average_frame_rasterizer_time_millis) | \(."90th_percentile_frame_rasterizer_time_millis") | \(.missed_frame_rasterizer_budget_count) |"' \
    "$results/scroll-$label.json" >> "$GITHUB_STEP_SUMMARY"
}

cat >> "$GITHUB_STEP_SUMMARY" <<'TABLE'
### Patient directory · 390 × 640 logical pixels

Linux profile mode on Xvfb. Each sample uses 1,000 aliases and five measured flings after warmup. This does not measure phone performance.

| Version | Frames | Mean build (ms) | Mean raster (ms) | P90 raster (ms) | Missed raster budget |
|---|---:|---:|---:|---:|---:|
TABLE

# Run just the current version on unrelated PRs. Manual runs include the pair.
if [[ -n "${BASE_SHA:-}" ]] && git diff --quiet "$BASE_SHA" HEAD -- \
    lib/features/patients integration_test/scroll_test.dart ../benchmarks/scroll.sh; then
  profile_directory "$current" current
  exit 0
fi

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
git -C "$root" archive "$baseline" app | tar -x -C "$scratch"
previous="$scratch/app"
cp -R "$RUNNER_TEMP/runner/linux" "$previous/linux"
# Both builds use the same test harness and resolved dependencies. The PR 8
# sources stay untouched. Its old manifest cannot enforce today's lockfile.
cp pubspec.yaml pubspec.lock "$previous/"
cp integration_test/scroll_test.dart "$previous/integration_test/"
cp test_driver/bench.dart "$previous/test_driver/"
(cd "$previous" && flutter pub get --offline --enforce-lockfile)

# Reverse order in the second pair to reduce launch order bias.
profile_directory "$previous" pr8-1
profile_directory "$current" current-1
profile_directory "$current" current-2
profile_directory "$previous" pr8-2
