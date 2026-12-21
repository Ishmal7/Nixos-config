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
  defaults = mk { services.backupPaths.enable = true; };
  on = mk { services.backupPaths = { enable = true; paths = [ "/home" "/var/my data" ]; schedule = "*-*-* 04:00:00"; }; };
  svc = on.config.systemd.services.backup-paths;
  tmr = on.config.systemd.timers.backup-paths;
  exec = svc.serviceConfig.ExecStart;
  checks = [
    (off.config.systemd.services ? backup-paths == false)
    (off.config.systemd.timers ? backup-paths == false)
    (defaults.config.services.backupPaths.paths == [ ])
    (defaults.config.services.backupPaths.schedule == "daily")
    (svc.description == "Backup paths")
    (svc.serviceConfig.Type == "oneshot")
    (lib.hasInfix (builtins.unsafeDiscardStringContext "${pkgs.restic}/bin/restic") exec)
    (lib.hasInfix "backup" exec)
    (lib.hasInfix "/home" exec)
    (lib.hasInfix (builtins.unsafeDiscardStringContext "'"'"'/var/my data'"'"'") exec || lib.hasInfix "\"/var/my data\"" exec)
    (tmr.timerConfig.OnCalendar == "*-*-* 04:00:00")
    (tmr.timerConfig.Persistent == true)
    (builtins.elem "timers.target" tmr.wantedBy)
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"')
test "$result" = "ok" || fail "$result"
echo PASS
