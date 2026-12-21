#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/fetchfeed.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  h = import '"$BENCH_LIB"'/lib/eval-module.nix;
  mk = extra: h { module = '"$ROOT"'/fetchfeed.nix; extra = extra; };
  pkgs = import <nixpkgs> { };
  lib = pkgs.lib;
  off = mk { };
  on = mk { services.fetchFeed = { enable = true; url = "https://example.com/feed.xml"; }; };
  custom = mk { services.fetchFeed = { enable = true; url = "https://example.org/rss"; outputDir = "/srv/feeds"; }; };
  svc = on.config.systemd.services.fetch-feed;
  csvc = custom.config.systemd.services.fetch-feed;
  sc = svc.serviceConfig;
  csc = csvc.serviceConfig;
  has = s: p: lib.hasInfix (builtins.unsafeDiscardStringContext p) s;
  checks = [
    (off.config.systemd.services ? fetch-feed == false)
    (svc.description == "Fetch feed")
    (builtins.elem "network-online.target" svc.after)
    (builtins.elem "network-online.target" svc.wants)
    (sc.Type == "oneshot")
    (has sc.ExecStart "${pkgs.curl}/bin/curl")
    (has sc.ExecStart "--fail")
    (has sc.ExecStart "--silent")
    (has sc.ExecStart "--show-error")
    (has sc.ExecStart "--output")
    (has sc.ExecStart "/var/lib/fetchfeed/feed.xml")
    (has sc.ExecStart "https://example.com/feed.xml")
    (sc.DynamicUser == true)
    (sc.StateDirectory == "fetchfeed")
    (builtins.elem "/var/lib/fetchfeed" sc.ReadWritePaths)
    (sc.ProtectSystem == "strict")
    (sc.ProtectHome == true)
    (sc.PrivateTmp == true)
    (sc.NoNewPrivileges == true)
    (has csc.ExecStart "/srv/feeds/feed.xml")
    (builtins.elem "/srv/feeds" csc.ReadWritePaths)
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"')
test "$result" = "ok" || fail "$result"
echo PASS
