#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/fixed.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  h = import '"$BENCH_LIB"'/lib/eval-module.nix;
  mk = extra: h { module = '"$ROOT"'/fixed.nix; extra = extra; };
  pkgs = import <nixpkgs> { };
  lib = pkgs.lib;
  off = mk { };
  defaults = mk { services.pinger.enable = true; };
  custom = mk { services.pinger = { enable = true; url = "https://status.example.org/ping"; interval = 60; }; };
  defSvc = defaults.config.systemd.services.pinger;
  defTmr = defaults.config.systemd.timers.pinger;
  cSvc = custom.config.systemd.services.pinger;
  cTmr = custom.config.systemd.timers.pinger;
  curl = builtins.unsafeDiscardStringContext "${pkgs.curl}/bin/curl";
  checks = [
    (off.config.systemd.services ? pinger == false)
    (off.config.systemd.timers ? pinger == false)
    (defaults.config.services.pinger.url == "https://example.com/health")
    (defaults.config.services.pinger.interval == 30)
    (defSvc.description == "Pinger")
    (builtins.elem "multi-user.target" defSvc.wantedBy)
    (defSvc.serviceConfig.Type == "oneshot")
    (lib.hasInfix curl defSvc.serviceConfig.ExecStart)
    (lib.hasInfix "--fail" defSvc.serviceConfig.ExecStart)
    (lib.hasInfix "--silent" defSvc.serviceConfig.ExecStart)
    (lib.hasInfix "--show-error" defSvc.serviceConfig.ExecStart)
    (lib.hasInfix "https://example.com/health" defSvc.serviceConfig.ExecStart)
    (builtins.elem "timers.target" defTmr.wantedBy)
    (defTmr.timerConfig.Unit == "pinger.service")
    (defTmr.timerConfig.OnUnitActiveSec == "30s")
    (custom.config.services.pinger.url == "https://status.example.org/ping")
    (custom.config.services.pinger.interval == 60)
    (lib.hasInfix "https://status.example.org/ping" cSvc.serviceConfig.ExecStart)
    (cTmr.timerConfig.OnUnitActiveSec == "60s")
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"' 2>/dev/null)
test "$result" = "ok" || fail "$result"
echo PASS
