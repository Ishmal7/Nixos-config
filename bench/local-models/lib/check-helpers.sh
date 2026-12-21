#!/usr/bin/env bash
# Shared preamble for task check scripts. Grader sets cwd to the scratch dir
# and BENCH_LIB to the bench/local-models directory.
set -euo pipefail

ROOT="$(pwd)"
: "${BENCH_LIB:?BENCH_LIB is not set}"

fail() {
  echo "CHECK FAIL: $*" >&2
  exit 1
}

run_nix_eval() {
  # Usage: out=$(run_nix_eval '<nix expression>')
  nix eval --impure --raw --expr "$1"
}
