#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/hello-daemon.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  h = import '"$BENCH_LIB"'/lib/eval-module.nix;
  mk = extra: h { module = '"$ROOT"'/hello-daemon.nix; extra = extra; };
  pkgs = import <nixpkgs> { };
  lib = pkgs.lib;
  off = mk { };
  defaults = mk { services.helloDaemon.enable = true; };
  on = mk { services.helloDaemon = { enable = true; package = pkgs.jq; listenAddress = "0.0.0.0"; port = 9090; extraArgs = [ "--foo" "bar baz" ]; }; };
  defSvc = defaults.config.systemd.services.hello-daemon;
  svc = on.config.systemd.services.hello-daemon;
  checks = [
    (off.config.systemd.services ? hello-daemon == false)
    (defaults.config.services.helloDaemon.package == pkgs.hello)
    (defaults.config.services.helloDaemon.listenAddress == "127.0.0.1")
    (defaults.config.services.helloDaemon.port == 8080)
    (defaults.config.services.helloDaemon.extraArgs == [ ])
    (defSvc.description == "Hello daemon")
    (builtins.elem "multi-user.target" defSvc.wantedBy)
    (builtins.elem "network.target" defSvc.after)
    (defSvc.serviceConfig.Restart == "on-failure")
    (defSvc.serviceConfig.DynamicUser == true)
    (defSvc.serviceConfig.ExecStart == "${lib.getExe pkgs.hello} --listen 127.0.0.1:8080")
    (svc.serviceConfig.ExecStart == "${lib.getExe pkgs.jq} --listen 0.0.0.0:9090 --foo '"'"'bar baz'"'"'")
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"')
test "$result" = "ok" || fail "$result"
echo PASS
