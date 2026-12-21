#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/pkg.nix" >/dev/null

out=$(nix build --impure --no-link --print-out-paths --expr "(import <nixpkgs> { }).callPackage $ROOT/pkg.nix { }" 2>/dev/null | tail -1)
test -d "$out/share/bench-data" || fail "missing share/bench-data"

cmp -s "$out/share/bench-data/one.txt" "$ROOT/data/one.txt" || fail "one.txt mismatch"
cmp -s "$out/share/bench-data/two.txt" "$ROOT/data/two.txt" || fail "two.txt mismatch"

index=$(cat "$out/share/bench-data/index.txt")
expected=$'one.txt 6\ntwo.txt 5'
test "$index" = "$expected" || fail "index.txt mismatch: [$index]"

echo PASS
