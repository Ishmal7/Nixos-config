#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/hosts/gamma.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  cfg = (builtins.getFlake "path:'"$ROOT"'").nixosConfigurations.gamma.config;
  alpha = cfg.systemd.services.worker-alpha;
  beta = cfg.systemd.services.worker-beta;
  checks = [
    (cfg.bench.hostName == "gamma")
    (cfg.bench.role == "server")
    (cfg.services.workers ? alpha)
    (cfg.services.workers ? beta)
    (cfg.services.workers ? disabled)
    (cfg.services.workers.alpha.enable == true)
    (cfg.services.workers.alpha.message == "alpha job")
    (cfg.services.workers.alpha.priority == 5)
    (cfg.services.workers.beta.enable == true)
    (cfg.services.workers.beta.message == "beta")
    (cfg.services.workers.beta.priority == 10)
    (cfg.services.workers.disabled.enable == false)
    (alpha.description == "Worker alpha")
    (builtins.elem "MESSAGE=alpha job" alpha.serviceConfig.Environment)
    (builtins.elem "PRIORITY=5" alpha.serviceConfig.Environment)
    (beta.description == "Worker beta")
    (builtins.elem "MESSAGE=beta" beta.serviceConfig.Environment)
    (builtins.elem "PRIORITY=10" beta.serviceConfig.Environment)
    (cfg.systemd.services ? worker-disabled == false)
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"' 2>/dev/null)
test "$result" = "ok" || fail "$result"
echo PASS
