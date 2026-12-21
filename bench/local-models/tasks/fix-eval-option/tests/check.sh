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
  defaults = mk { services.cacheCleaner.enable = true; };
  on = mk { services.cacheCleaner = { enable = true; directory = "/srv/cache"; }; };
  svc = defaults.config.systemd.services.cache-cleaner;
  checks = [
    (off.config.systemd.services ? cache-cleaner == false)
    (builtins.elem "d /var/cache/cleaner 0755 root root -" off.config.systemd.tmpfiles.rules == false)
    (defaults.config.services.cacheCleaner.directory == "/var/cache/cleaner")
    (builtins.elem "d /var/cache/cleaner 0755 root root -" defaults.config.systemd.tmpfiles.rules)
    (builtins.elem "d /srv/cache 0755 root root -" on.config.systemd.tmpfiles.rules)
    (svc.description == "Cache cleaner")
    (svc.serviceConfig.Type == "oneshot")
    (lib.hasInfix (builtins.unsafeDiscardStringContext "${pkgs.coreutils}/bin/true") svc.serviceConfig.ExecStart)
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"')
test "$result" = "ok" || fail "$result"
echo PASS
