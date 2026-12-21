#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/refactored.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  h = import '"$BENCH_LIB"'/lib/eval-module.nix;
  orig = extra: h { module = '"$ROOT"'/original.nix; extra = extra; };
  refac = extra: h { module = '"$ROOT"'/refactored.nix; extra = extra; };
  pkgs = import <nixpkgs> { };
  pickOne = s:
    if s ? description then {
      description = s.description;
      wantedBy = s.wantedBy;
      type = s.serviceConfig.Type;
      exec = s.serviceConfig.ExecStart;
      env = s.serviceConfig.Environment;
    } else null;
  pick = c: let s = c.config.systemd.services; in {
    alpha = if s ? worker-alpha then pickOne s.worker-alpha else null;
    beta = if s ? worker-beta then pickOne s.worker-beta else null;
  };
  configs = [
    { }
    { services.workerPair.enable = true; }
    { services.workerPair = { enable = true; withBeta = false; }; }
    { services.workerPair = { enable = true; withBeta = true; package = pkgs.jq; message = "custom msg"; }; }
  ];
  same = builtins.all (extra: pick (orig extra) == pick (refac extra)) configs;
  src = builtins.readFile '"$ROOT"'/refactored.nix;
  generated = (builtins.match ".*genAttrs.*" src != null) || (builtins.match ".*mapAttrs.*" src != null);
  checks = [ same generated ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"' 2>/dev/null)
test "$result" = "ok" || fail "$result"
echo PASS
