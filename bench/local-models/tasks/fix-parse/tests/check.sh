#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/fixed.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  h = import '"$BENCH_LIB"'/lib/eval-module.nix;
  mk = extra: h { module = '"$ROOT"'/fixed.nix; extra = extra; };
  off = mk { };
  defaults = mk { services.demoText.enable = true; };
  on = mk { services.demoText = { enable = true; text = "custom"; }; };
  checks = [
    (off.config.environment.etc ? "demo-text" == false)
    (defaults.config.services.demoText.enable == true)
    (defaults.config.services.demoText.text == "hello")
    (defaults.config.environment.etc."demo-text".text == "hello")
    (on.config.services.demoText.text == "custom")
    (on.config.environment.etc."demo-text".text == "custom")
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"')
test "$result" = "ok" || fail "$result"
echo PASS
