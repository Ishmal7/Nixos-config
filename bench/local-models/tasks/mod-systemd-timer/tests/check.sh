#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/hello-timer.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  h = import '"$BENCH_LIB"'/lib/eval-module.nix;
  mk = extra: h { module = '"$ROOT"'/hello-timer.nix; extra = extra; };
  pkgs = import <nixpkgs> { };
  off = mk { };
  defaults = mk { services.helloTimer.enable = true; };
  on = mk { services.helloTimer = { enable = true; message = "hi"; schedule = "*-*-* 03:00:00"; }; };
  svc = on.config.systemd.services.hello-timer;
  tmr = on.config.systemd.timers.hello-timer;
  checks = [
    (off.config.systemd.services ? hello-timer == false)
    (off.config.systemd.timers ? hello-timer == false)
    (defaults.config.services.helloTimer.message == "hello")
    (defaults.config.services.helloTimer.schedule == "daily")
    (on.config.services.helloTimer.message == "hi")
    (svc != null)
    (svc.description == "Print hello message")
    (svc.serviceConfig.Type == "oneshot")
    (svc.serviceConfig.ExecStart == "${pkgs.hello}/bin/hello")
    (builtins.elem "MESSAGE=hi" svc.serviceConfig.Environment)
    (tmr != null)
    (tmr.timerConfig.OnCalendar == "*-*-* 03:00:00")
    (tmr.timerConfig.Persistent == true)
    (builtins.elem "timers.target" tmr.wantedBy)
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"')
test "$result" = "ok" || fail "$result"
echo PASS
