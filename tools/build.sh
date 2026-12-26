#!/usr/bin/env bash
# Builds this repository against the pinned outcome-lang.
#
#   tools/build.sh              the coordinator (olcoord) and the compiler (ol)
#   tools/build.sh test         the unit tests
#   tools/build.sh TARGET...    those dune targets
#
# Needs OCaml 5 with dune, zarith, sqlite3 and digestif (opam). The proofs and
# the service's own tests are scripts/verify-delegation.sh.
# OUTCOME_LANG=DIR takes outcome-lang from a clone in DIR instead of fetching it.
set -euo pipefail
cd "$(dirname "$0")/.."
tools/outcome-lang.sh
dune=(dune)
command -v dune >/dev/null || dune=(opam exec -- dune)
case "${1:-}" in
  "") exec "${dune[@]}" build coordinator/olcoord.exe outcome-lang/runtime/bin/ol.exe ;;
  test) shift; exec "${dune[@]}" build @delegation_test/runtest @coordinator_test/runtest "$@" ;;
  *) exec "${dune[@]}" build "$@" ;;
esac
