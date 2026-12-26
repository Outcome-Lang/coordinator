#!/usr/bin/env bash
# Build the proofs/extraction, audit assumptions, then exercise the real service.
# Fails if any audited theorem depends on an axiom, or if the committed
# extracted implementation differs from what the proofs extract.
#
# Usage:
#   bash scripts/verify-delegation.sh                 # everything below
#   bash scripts/verify-delegation.sh --proofs        # the proofs only (needs rocq 9.0)
#   bash scripts/verify-delegation.sh --runtime-only  # build, unit tests, HTTP and HTTPS tests
#                                                     # (needs OCaml 5 with dune, python3, openssl)
#
# The pinned outcome-lang is fetched first (tools/outcome-lang.sh; OUTCOME_LANG=DIR
# takes it from a clone). OL_ROCQ_SWITCH and OL_SWITCH name the opam switches to use
# for the two parts, when they are not the current one; JOBS (default 2) is the
# number of proof jobs.
set -euo pipefail
cd "$(dirname "$0")/.."

in_switch() {
  local switch=$1; shift
  if [ -n "$switch" ]; then opam exec --switch="$switch" -- "$@"; else "$@"; fi
}

run_proofs() {
  local rocq=(in_switch "${OL_ROCQ_SWITCH:-}")
  committed=$(mktemp -d)
  trap 'rm -rf "$committed"' EXIT
  cp delegation/delegation_core.ml delegation/delegation_core.mli "$committed"/
  "${rocq[@]}" rocq makefile -f _CoqProject -o Makefile.rocq
  # Always re-extract, even when the .vo files are up to date.
  rm -f extraction/ExtractDelegation.vo
  "${rocq[@]}" make -f Makefile.rocq -j"${JOBS:-2}"
  for f in delegation_core.ml delegation_core.mli; do
    if ! cmp -s "$committed/$f" "delegation/$f"; then
      echo "FAIL: delegation/$f differs from the extraction of the proofs" >&2
      echo "      (it has been regenerated in place; review and commit it)" >&2
      exit 1
    fi
  done
  audit=$("${rocq[@]}" rocq compile -Q theories OC -Q outcome-lang/theories OC -Q extraction OC.Extraction \
    extraction/DelegationAssumptions.v 2>&1)
  printf "%s\n" "$audit"
  expected=$(grep -c "^Print Assumptions" extraction/DelegationAssumptions.v)
  closed=$(printf "%s\n" "$audit" | grep -c "^Closed under the global context$" || true)
  if [ "$closed" != "$expected" ]; then
    echo "FAIL: $closed of $expected audited theorems are closed under the global context" >&2
    exit 1
  fi
  echo "assumption audit: all $expected theorems closed under the global context"
}

run_runtime() {
  local py="${PYTHON:-python3}" ocaml=(in_switch "${OL_SWITCH:-}")
  command -v "$py" >/dev/null 2>&1 || py=python
  "${ocaml[@]}" tools/build.sh
  "${ocaml[@]}" tools/build.sh test --force
  "$py" tests/delegation_http_checks.py _build/default/coordinator/olcoord.exe \
    _build/default/outcome-lang/runtime/bin/ol.exe
}

case "${1:-}" in
  "") tools/outcome-lang.sh; run_proofs; run_runtime ;;
  --proofs) tools/outcome-lang.sh; run_proofs ;;
  --runtime-only) run_runtime ;;
  *)
    echo "usage: bash scripts/verify-delegation.sh [--proofs | --runtime-only]" >&2
    exit 2
    ;;
esac
