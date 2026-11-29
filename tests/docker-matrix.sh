#!/usr/bin/env bash
# Test setup.sh in real Linux containers (and the macOS target under bash 3.2).
#   NEWPC_SETUP_PASSWORD=<pw> bash tests/docker-matrix.sh [image ...]
# Real installs happen only inside throwaway containers (--rm). Needs Docker.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
src="$here"; command -v cygpath >/dev/null 2>&1 && src="$(cygpath -m "$here")"
: "${NEWPC_SETUP_PASSWORD:?set NEWPC_SETUP_PASSWORD}"
export MSYS_NO_PATHCONV=1
images=("$@"); [ ${#images[@]} -eq 0 ] && images=(ubuntu:24.04 debian:12-slim fedora:41 archlinux:latest alpine:3.20 bash:3.2)
pass=0; fail=0
check() { if [ "$2" = 0 ]; then pass=$((pass + 1)); echo "PASS $1"; else fail=$((fail + 1)); echo "FAIL $1"; fi; }

for img in "${images[@]}"; do
  echo "=== $img"
  prep=""; target=""; real="git,jq,ripgrep,7zip,curl"
  case "$img" in
    alpine*) prep="apk add --no-cache bash >/dev/null &&" ;;
    bash:3.2*) prep="apk add --no-cache perl >/dev/null &&"; target="NEWPC_TARGET=mac"; real="" ;;
  esac
  out="$(docker run --rm -e NEWPC_SETUP_PASSWORD -v "$src:/src:ro" "$img" sh -c "
    $prep
    r() { echo \"--- \$*\"; $target bash /src/setup.sh \"\$@\"; echo \"rc=\$?\"; }
    r --list
    NEWPC_SETUP_PASSWORD=wrong r --all --dry-run --yes
    r --all --dry-run --yes
    r --only nosuch --yes
    r --only claudecode,chrome --dry-run --yes
    if [ -n '$real' ]; then r --only $real --yes; r --only $real --yes; fi
  " 2>&1)"
  echo "$out" > "${TMPDIR:-/tmp}/npsmatrix-${img//[:\/]/_}.log"
  blk() { printf '%s\n' "$out" | awk -v h="--- $1" 'index($0,h)==1{f=1;next} /^--- /{if(f)exit} f'; }
  b="$(blk '--list')";                        printf '%s' "$b" | grep -q 'rc=0' && printf '%s' "$b" | grep -q 'claudecode'; check "$img list" $?
  printf '%s\n' "$out" | grep -q 'Wrong password (NEWPC_SETUP_PASSWORD)'; check "$img wrong password refused" $?
  printf '%s\n' "$out" | grep -q 'DRY RUN'; check "$img dry-run all" $?
  b="$(blk '--only nosuch --yes')";            printf '%s' "$b" | grep -q 'rc=2'; check "$img unknown key -> 2" $?
  if [ -n "$real" ]; then
    n_ok="$(printf '%s\n' "$out" | grep -c -- '-> ok')"
    n_skip="$(printf '%s\n' "$out" | grep -c -- '-> skipped (already installed)')"
    [ "$n_ok" -ge 4 ] && [ $((n_ok + n_skip)) -ge 10 ]; check "$img real install 5 items (ok=$n_ok, pre-installed counted as skipped)" $?
    [ "$n_skip" -ge 5 ]; check "$img second run skips installed (skipped=$n_skip)" $?
  else
    printf '%s\n' "$out" | grep -q 'brew install --cask google-drive'; check "$img mac plan uses casks" $?
    printf '%s\n' "$out" | grep -q 'clipfox_mac'; check "$img mac plan has ClipFox" $?
  fi
done
echo
echo "RESULT pass=$pass fail=$fail  (logs: ${TMPDIR:-/tmp}/npsmatrix-*.log)"
[ $fail = 0 ]
