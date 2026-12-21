#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/appdata.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  h = import '"$BENCH_LIB"'/lib/eval-module.nix;
  mk = extra: h { module = '"$ROOT"'/appdata.nix; extra = extra; };
  off = mk { };
  defaults = mk { services.appData.enable = true; };
  on = mk { services.appData = { enable = true; user = "svcuser"; group = "svcgroup"; directory = "/srv/data"; mode = "0700"; }; };
  defUser = defaults.config.users.users.appdata;
  svcUser = on.config.users.users.svcuser;
  checks = [
    (off.config.users.users ? appdata == false)
    (builtins.elem "d /var/lib/appdata 0750 appdata appdata -" off.config.systemd.tmpfiles.rules == false)
    (defUser.isSystemUser == true)
    (defUser.group == "appdata")
    (defUser.home == "/var/lib/appdata")
    (defUser.createHome == true)
    (defaults.config.users.groups ? appdata)
    (builtins.elem "d /var/lib/appdata 0750 appdata appdata -" defaults.config.systemd.tmpfiles.rules)
    (svcUser.isSystemUser == true)
    (svcUser.group == "svcgroup")
    (svcUser.home == "/srv/data")
    (on.config.users.groups ? svcgroup)
    (builtins.elem "d /srv/data 0700 svcuser svcgroup -" on.config.systemd.tmpfiles.rules)
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"')
test "$result" = "ok" || fail "$result"
echo PASS
