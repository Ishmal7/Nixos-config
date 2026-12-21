#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/hosts/beta.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  cfg = (builtins.getFlake "path:'"$ROOT"'").nixosConfigurations.beta.config;
  parsed = builtins.fromJSON cfg.environment.etc."net/endpoints.json".text;
  failed = builtins.filter (a: !a.assertion && builtins.match ".*services\\.net.*" a.message != null) cfg.assertions;
  checks = [
    (cfg.bench.hostName == "beta")
    (cfg.bench.role == "client")
    (cfg.services.net.enable == true)
    (cfg.services.net.bind == "0.0.0.0")
    (cfg.services.net.ports == [ 8080 8443 ])
    (cfg.services.net.allowPublic == true)
    (parsed.bind == "0.0.0.0")
    (parsed.ports == [ 8080 8443 ])
    (failed == [ ])
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"' 2>/dev/null)
test "$result" = "ok" || fail "$result"
echo PASS
