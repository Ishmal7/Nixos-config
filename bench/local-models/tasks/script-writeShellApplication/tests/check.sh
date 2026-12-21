#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/greet.nix" >/dev/null

out=$(nix build --impure --no-link --print-out-paths --expr "(import <nixpkgs> { }).callPackage $ROOT/greet.nix { }" 2>/dev/null | tail -1)
test -x "$out/bin/greet" || fail "built output missing bin/greet"

work=$(mktemp -d "$ROOT/.run.XXXXXX")
trap 'rm -rf "$work"' EXIT
cp "$ROOT/names.txt" "$work/names.txt"

bwrap_bin="$(nix build --impure --no-link --print-out-paths nixpkgs#bubblewrap 2>/dev/null | tail -1)/bin/bwrap"
test -x "$bwrap_bin" || fail "bubblewrap not found"

run_sandbox() {
  "$bwrap_bin" \
    --ro-bind /nix /nix \
    --bind "$work" /work \
    --chdir /work \
    --unshare-net \
    --unshare-pid \
    --die-with-parent \
    --proc /proc \
    --dev /dev \
    --clearenv \
    --setenv PATH /bin \
    "$@"
}

actual=$(run_sandbox "$out/bin/greet" alice bob)
expected=$'Hello, alice!\nHello, bob!'
test "$actual" = "$expected" || fail "argument mode: got [$actual]"

actual=$(run_sandbox "$out/bin/greet" < "$work/names.txt")
expected=$'Hello, alice!\nHello, bob!'
test "$actual" = "$expected" || fail "stdin mode: got [$actual]"

actual=$(run_sandbox "$out/bin/greet" --shout alice bob)
expected=$'HELLO, ALICE!\nHELLO, BOB!'
test "$actual" = "$expected" || fail "shout mode: got [$actual]"

actual=$(run_sandbox "$out/bin/greet" --shout < "$work/names.txt")
expected=$'HELLO, ALICE!\nHELLO, BOB!'
test "$actual" = "$expected" || fail "shout stdin mode: got [$actual]"

set +e
err=$(run_sandbox "$out/bin/greet" --bogus 2>&1 >/dev/null)
code=$?
set -e
test "$code" -eq 2 || fail "unknown option exit code was $code"
case "$err" in
  *"greet: unknown option: --bogus"*) ;;
  *) fail "unknown option stderr: $err" ;;
esac

echo PASS
