#!/usr/bin/env bash
# glibc compatibility checks for PyInstaller frozen Linux bundles.
# Policy: prebuilt x86_64 artifacts target glibc 2.35+ (Ubuntu 22.04 baseline).
set -euo pipefail

# shellcheck disable=SC2034
CURSOR_USAGE_MIN_HOST_GLIBC="2.35"
CURSOR_USAGE_LAST_HOST_GLIBC=""
CURSOR_USAGE_LAST_PAYLOAD_GLIBC=""
CURSOR_USAGE_LAST_SMOKE_LOG=""

cursor_usage_host_glibc_version() {
  local raw=""
  if command -v getconf >/dev/null 2>&1; then
    raw="$(getconf GNU_LIBC_VERSION 2>/dev/null || true)"
    # "glibc 2.35" -> "2.35"
    raw="${raw#* }"
    raw="${raw%% *}"
    raw="${raw//$'\r'/}"
    if [[ "$raw" =~ ^[0-9]+\.[0-9]+ ]]; then
      printf '%s' "$raw"
      return 0
    fi
  fi
  if command -v ldd >/dev/null 2>&1; then
    local banner
    # Read the full banner. Piping to head under pipefail fails when ldd gets SIGPIPE.
    banner="$(ldd --version 2>&1 || true)"
    banner="${banner%%$'\n'*}"
    if [[ "$banner" =~ ([0-9]+\.[0-9]+) ]]; then
      printf '%s' "${BASH_REMATCH[1]}"
      return 0
    fi
  fi
  return 1
}

# Print max GLIBC_x.yy required by the frozen binary and _internal shared libs.
# Exit 2 if objdump is missing; exit 1 if _internal is absent.
cursor_usage_payload_max_glibc() {
  local payload_dir="$1"
  local internal="${payload_dir}/_internal"
  if [[ ! -d "$internal" ]]; then
    echo "Cursor Usage payload missing _internal/: $internal" >&2
    return 1
  fi
  if ! command -v objdump >/dev/null 2>&1; then
    return 2
  fi
  local tmp so
  tmp="$(mktemp)"
  if [[ -f "${payload_dir}/cursor-usage" ]]; then
    objdump -T "${payload_dir}/cursor-usage" 2>/dev/null | grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' >>"$tmp" || true
  fi
  while IFS= read -r -d '' so; do
    objdump -T "$so" 2>/dev/null | grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' >>"$tmp" || true
  done < <(find "$internal" -type f \( -name '*.so' -o -name '*.so.*' \) -print0 2>/dev/null || true)

  if [[ ! -s "$tmp" ]]; then
    rm -f "$tmp"
    printf '%s' "0"
    return 0
  fi
  local max
  max="$(sed 's/^GLIBC_//' "$tmp" | sort -Vu | tail -n1)"
  rm -f "$tmp"
  max="${max//$'\r'/}"
  printf '%s' "$max"
}

# True when version $1 is greater than or equal to version $2.
cursor_usage_version_ge() {
  local a="$1"
  local b="$2"
  local sorted first
  sorted="$(printf '%s\n%s\n' "$a" "$b" | sort -V)"
  first="${sorted%%$'\n'*}"
  [[ "$first" == "$b" ]]
}

# Assert host meets minimum and bundled libs do not exceed host glibc.
# Sets CURSOR_USAGE_LAST_HOST_GLIBC and CURSOR_USAGE_LAST_PAYLOAD_GLIBC.
cursor_usage_assert_glibc_compat() {
  local payload_dir="$1"
  local host max payload_rc
  host="$(cursor_usage_host_glibc_version)" || {
    CURSOR_USAGE_LAST_HOST_GLIBC="unknown"
    CURSOR_USAGE_LAST_PAYLOAD_GLIBC="unknown"
    echo "Could not determine host glibc version." >&2
    return 1
  }
  CURSOR_USAGE_LAST_HOST_GLIBC="$host"
  if ! cursor_usage_version_ge "$host" "$CURSOR_USAGE_MIN_HOST_GLIBC"; then
    CURSOR_USAGE_LAST_PAYLOAD_GLIBC="unknown"
    echo "Host glibc $host is below minimum $CURSOR_USAGE_MIN_HOST_GLIBC." >&2
    return 1
  fi
  payload_rc=0
  max="$(cursor_usage_payload_max_glibc "$payload_dir")" || payload_rc=$?
  if [[ "$payload_rc" -eq 2 ]]; then
    CURSOR_USAGE_LAST_PAYLOAD_GLIBC="not-scanned"
    echo "objdump not found; skipping bundled glibc scan (launch check still runs)." >&2
    return 0
  fi
  if [[ "$payload_rc" -ne 0 ]]; then
    CURSOR_USAGE_LAST_PAYLOAD_GLIBC="unknown"
    return "$payload_rc"
  fi
  CURSOR_USAGE_LAST_PAYLOAD_GLIBC="$max"
  if [[ "$max" != "0" ]] && ! cursor_usage_version_ge "$host" "$max"; then
    echo "Bundled libraries need glibc $max but this system provides $host." >&2
    return 1
  fi
  return 0
}

cursor_usage_glibc_failure_message() {
  local host="${CURSOR_USAGE_LAST_HOST_GLIBC:-unknown}"
  local max="${CURSOR_USAGE_LAST_PAYLOAD_GLIBC:-unknown}"
  local detail="Host glibc: ${host}."
  if [[ -n "$max" && "$max" != "unknown" && "$max" != "not-scanned" ]]; then
    detail="${detail} Bundled libraries require up to glibc ${max}."
  fi
  cursor_usage_incompat_user_message "$detail"
}

cursor_usage_smoke_frozen_binary() {
  local binary="$1"
  local timeout_sec="${CURSOR_USAGE_SMOKE_TIMEOUT_SEC:-60}"
  local smoke_ms="${2:-2000}"
  CURSOR_USAGE_LAST_SMOKE_LOG=""
  if [[ ! -f "$binary" ]]; then
    CURSOR_USAGE_LAST_SMOKE_LOG="Binary not found: $binary"
    echo "$CURSOR_USAGE_LAST_SMOKE_LOG" >&2
    return 1
  fi
  if ! command -v timeout >/dev/null 2>&1; then
    CURSOR_USAGE_LAST_SMOKE_LOG="timeout command not found; cannot run launch check."
    echo "$CURSOR_USAGE_LAST_SMOKE_LOG" >&2
    return 1
  fi
  chmod +x "$binary" 2>/dev/null || true
  local err_file rc
  err_file="$(mktemp)"
  rc=0
  QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}" \
    CURSOR_USAGE_TRAY_SMOKE_MS="$smoke_ms" \
    timeout "$timeout_sec" "$binary" </dev/null >"$err_file" 2>&1 || rc=$?
  CURSOR_USAGE_LAST_SMOKE_LOG="$(cat "$err_file" 2>/dev/null || true)"
  rm -f "$err_file"
  if [[ "$rc" -eq 0 ]]; then
    CURSOR_USAGE_LAST_SMOKE_LOG=""
    return 0
  fi
  if [[ "$rc" -eq 124 ]]; then
    CURSOR_USAGE_LAST_SMOKE_LOG="${CURSOR_USAGE_LAST_SMOKE_LOG}"$'\n'"Launch check timed out after ${timeout_sec}s."
  fi
  if [[ -n "$CURSOR_USAGE_LAST_SMOKE_LOG" ]]; then
    printf '%s\n' "$CURSOR_USAGE_LAST_SMOKE_LOG" >&2
  fi
  return 1
}

cursor_usage_trim_log() {
  local text="${1:-}"
  local trimmed
  trimmed="$(printf '%s\n' "$text" | tail -n 40)"
  if ((${#trimmed} > 2500)); then
    printf '%s\n' "${trimmed: -2500}"
    return 0
  fi
  printf '%s\n' "$trimmed"
}

cursor_usage_smoke_log_is_glibc() {
  printf '%s\n' "${1:-}" | grep -qE 'GLIBC_[0-9]|version `GLIBC_'
}

cursor_usage_smoke_log_is_missing_library() {
  printf '%s\n' "${1:-}" | grep -qE 'error while loading shared libraries|cannot open shared object file|Could not load the Qt platform plugin'
}

cursor_usage_incompat_user_message() {
  local detail="${1:-}"
  cat <<EOF
This installer is not compatible with your system.

Supported: Linux x86_64 with glibc ${CURSOR_USAGE_MIN_HOST_GLIBC} or newer (for example Ubuntu 22.04 LTS and later).

${detail}

Workaround: install from source — clone the repository, run:
  pip install -e ".[dev]"
  cursor-usage tray

See docs/DEVELOPMENT.md in the project repository.
EOF
}

cursor_usage_smoke_failure_message() {
  local log="${1:-}"
  local excerpt
  excerpt="$(cursor_usage_trim_log "$log")"
  if cursor_usage_smoke_log_is_glibc "$log"; then
    cursor_usage_incompat_user_message "Launch check output:"
    printf '\n%s\n' "$excerpt"
    return 0
  fi
  if cursor_usage_smoke_log_is_missing_library "$log"; then
    cat <<EOF
Cursor Usage could not start because required system libraries are missing.

Re-run the installer and accept the system library prompt (tray, EGL, and XCB packages).

Details:
${excerpt}
EOF
    return 0
  fi
  cat <<EOF
Cursor Usage failed its launch check and was not installed.

Details:
${excerpt}

Workaround: install from source — see docs/DEVELOPMENT.md:
  pip install -e ".[dev]"
  cursor-usage tray
EOF
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  case "${1:-}" in
    --print-max-glibc)
      cursor_usage_payload_max_glibc "${2:?payload dir}"
      ;;
    --verify-payload)
      cursor_usage_assert_glibc_compat "${2:?payload dir}"
      ;;
    --smoke)
      cursor_usage_smoke_frozen_binary "${2:?binary}" "${3:-2000}"
      ;;
    *)
      echo "Usage: $0 --print-max-glibc DIR | --verify-payload DIR | --smoke BINARY [MS]" >&2
      exit 2
      ;;
  esac
fi
