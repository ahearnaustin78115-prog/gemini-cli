#!/usr/bin/env bash
set -Eeuo pipefail

# Public, read-only checks only. No exploit payloads or authentication attempts.

TARGET="${1:-mybusiness.gokinetic.com}"
OUTPUT_DIR="${2:-php2shell-report-$(date -u +%Y%m%dT%H%M%SZ)}"

if [[ ! "$TARGET" =~ ^[A-Za-z0-9.-]+$ ]]; then
  printf 'Invalid hostname: %s\n' "$TARGET" >&2
  exit 2
fi

if ! command -v curl >/dev/null 2>&1 || ! command -v getent >/dev/null 2>&1; then
  printf 'This script requires curl and getent.\n' >&2
  exit 2
fi

mkdir -p "$OUTPUT_DIR"
REPORT="$OUTPUT_DIR/report.txt"
BASE_URL="https://$TARGET"

{
  printf 'PHP exposure check\n'
  printf 'Target: %s\n' "$TARGET"
  printf 'Started (UTC): %s\n\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  printf '%s\n' '== DNS =='
  if getent ahosts "$TARGET"; then
    printf 'DNS lookup: PASS\n'
  else
    printf 'DNS lookup: FAIL\n'
  fi

  printf '\n%s\n' '== TLS and HTTP headers =='
  curl --silent --show-error --location --max-time 15 \
    --connect-timeout 5 --output /dev/null --dump-header "$OUTPUT_DIR/headers.txt" \
    --write-out 'HTTPS request: %{http_code}\nTLS version: %{ssl_version}\nTLS verification result: %{ssl_verify_result}\n' \
    "$BASE_URL/" || printf 'HTTPS request: FAIL (see curl output above)\n'

  if [[ -s "$OUTPUT_DIR/headers.txt" ]]; then
    grep -Eai '^(HTTP/|server:|x-powered-by:|content-security-policy:|strict-transport-security:|x-frame-options:|x-content-type-options:)' \
      "$OUTPUT_DIR/headers.txt" || true
  fi

  printf '\n%s\n' '== Common PHP shell indicators =='
  printf '%-24s %-8s %s\n' 'Path' 'Status' 'Finding'
  while IFS= read -r path; do
    status="$(curl --silent --show-error --location --max-time 10 \
      --connect-timeout 5 --output /dev/null --write-out '%{http_code}' \
      "$BASE_URL$path" || printf '000')"
    finding='not reachable'
    case "$status" in
      200) finding='review manually; endpoint exists' ;;
      401|403) finding='protected endpoint exists; review manually' ;;
      404) finding='not found' ;;
      000) finding='request failed' ;;
    esac
    printf '%-24s %-8s %s\n' "$path" "$status" "$finding"
  done <<'EOF'
/phpinfo.php
/info.php
/shell.php
/cmd.php
/c99.php
/r57.php
EOF

  printf '\n%s\n' '== Interpretation =='
  printf '%s\n' 'A 200/401/403 response for a shell-indicator path is not proof of compromise.'
  printf '%s\n' 'Inspect confirmed files and server logs through authorized administrative access.'
  printf 'Completed (UTC): %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} 2>&1 | tee "$REPORT"

printf '\nReport written to %s\n' "$REPORT"
