#!/usr/bin/env bash
set -euo pipefail
source "$BENCH_LIB/lib/check-helpers.sh"

nix-instantiate --parse "$ROOT/webroot.nix" >/dev/null

result=$(nix eval --impure --raw --expr '
let
  h = import '"$BENCH_LIB"'/lib/eval-module.nix;
  mk = extra: h { module = '"$ROOT"'/webroot.nix; extra = extra; };
  base = mk { };
  off = mk { };
  defaults = mk { services.webRoot.enable = true; };
  bad = mk { services.webRoot = { enable = true; environment = "prod"; }; };
  good = mk { services.webRoot = { enable = true; environment = "prod"; acmeEmail = "ops@example.com"; }; };
  on = mk { services.webRoot = { enable = true; hostName = "app.example"; port = 9443; environment = "prod"; acmeEmail = "ops@example.com"; extraAllowedHosts = [ "a.example" "b.example" ]; }; };
  falseCount = c: builtins.length (builtins.filter (a: !a.assertion) c.config.assertions);
  parsed = builtins.fromJSON on.config.environment.etc."webroot/config.json".text;
  checks = [
    (off.config.environment.etc ? "webroot/config.json" == false)
    (defaults.config.services.webRoot.hostName == "example.local")
    (defaults.config.services.webRoot.port == 8080)
    (defaults.config.services.webRoot.environment == "dev")
    (defaults.config.services.webRoot.acmeEmail == null)
    (defaults.config.services.webRoot.extraAllowedHosts == [ ])
    (falseCount bad > falseCount base)
    (falseCount good == falseCount base)
    (parsed.hostName == "app.example")
    (parsed.port == 9443)
    (parsed.environment == "prod")
    (parsed.acmeEmail == "ops@example.com")
    (parsed.allowedHosts == [ "a.example" "b.example" ])
  ];
in if builtins.all (x: x) checks then "ok" else throw "failed checks: ${builtins.toJSON checks}"')
test "$result" = "ok" || fail "$result"
echo PASS
