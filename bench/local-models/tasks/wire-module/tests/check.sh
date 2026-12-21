#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/hosts/alpha.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  cfg = (builtins.getFlake "path:'"$ROOT"'").nixosConfigurations.alpha.config;
  checks = [
    (cfg.bench.hostName == "alpha")
    (cfg.bench.role == "server")
    (cfg.services.hello.enable == true)
    (cfg.services.hello.greeting == "welcome alpha")
    (cfg.environment.etc."hello-greeting".text == "welcome alpha")
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"' 2>/dev/null)
test "$result" = "ok" || fail "$result"
echo PASS
