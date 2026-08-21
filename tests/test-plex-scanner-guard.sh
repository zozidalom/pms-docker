#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
wrapper="$repo_root/root/usr/local/lib/plex-scanner-guard/plex-media-scanner-wrapper"
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT

mkdir -p "$test_root/tv/release" "$test_root/movies/release"
touch "$test_root/tv/release/episode.mkv" "$test_root/movies/release/movie.mkv"
fake="$test_root/fake-scanner"
printf '#!/usr/bin/env bash\nprintf "REAL %%s\\n" "$*"\n' >"$fake"
chmod +x "$fake"

run_guard() {
  PLEX_SCANNER_REAL="$fake" \
  PLEX_TARGET_SCAN_ROOTS="$test_root/tv:$test_root/movies" \
  PLEX_SCANNER_GUARD_DRY_RUN=1 \
  "$wrapper" "$@"
}

run_guard --analyze --item 42 >/dev/null
run_guard --scan --section 3 --directory "$test_root/tv/release" >/dev/null

if run_guard --scan --section 3 >/dev/null 2>&1; then
  echo "unscoped scan unexpectedly allowed" >&2
  exit 1
fi
if run_guard --scan --directory "$test_root/tv" >/dev/null 2>&1; then
  echo "library-root scan unexpectedly allowed" >&2
  exit 1
fi
if run_guard --analyze-deeply --item 42 >/dev/null 2>&1; then
  echo "deep analysis unexpectedly allowed" >&2
  exit 1
fi
if run_guard --reset --section 3 >/dev/null 2>&1; then
  echo "reset unexpectedly allowed" >&2
  exit 1
fi

echo "plex scanner guard tests passed"
