#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/stack.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  h = import '"$BENCH_LIB"'/lib/eval-module.nix;
  mk = extra: h { module = '"$ROOT"'/stack.nix; extra = extra; };
  pkgs = import <nixpkgs> { };
  lib = pkgs.lib;
  off = mk { };
  defaults = mk { services.stack.enable = true; };
  on = mk { services.stack = { enable = true; package = pkgs.jq; frontendPort = 4000; backendPort = 9000; }; };
  dbe = defaults.config.systemd.services.stack-backend;
  dfe = defaults.config.systemd.services.stack-frontend;
  be = on.config.systemd.services.stack-backend;
  fe = on.config.systemd.services.stack-frontend;
  checks = [
    (off.config.systemd.services ? stack-backend == false)
    (off.config.systemd.services ? stack-frontend == false)
    (defaults.config.services.stack.package == pkgs.hello)
    (defaults.config.services.stack.frontendPort == 3000)
    (defaults.config.services.stack.backendPort == 8000)
    (dbe.description == "Stack backend")
    (dbe.serviceConfig.Restart == "on-failure")
    (dbe.serviceConfig.ExecStart == "${lib.getExe pkgs.hello} --backend 8000")
    (builtins.elem "multi-user.target" dbe.wantedBy)
    (dfe.description == "Stack frontend")
    (dfe.serviceConfig.Restart == "on-failure")
    (dfe.serviceConfig.ExecStart == "${lib.getExe pkgs.hello} --frontend 3000")
    (builtins.elem "stack-backend.service" dfe.after)
    (builtins.elem "stack-backend.service" dfe.wants)
    (builtins.elem "multi-user.target" dfe.wantedBy)
    (be.serviceConfig.ExecStart == "${lib.getExe pkgs.jq} --backend 9000")
    (fe.serviceConfig.ExecStart == "${lib.getExe pkgs.jq} --frontend 4000")
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"')
test "$result" = "ok" || fail "$result"
echo PASS
