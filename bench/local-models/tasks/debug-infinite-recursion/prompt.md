The following NixOS module fails to evaluate with `error: infinite recursion encountered` when `services.pinger.enable = true`:

```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.services.pinger;
in
{
  options.services.pinger = {
    enable = lib.mkEnableOption "pinger";
    url = lib.mkOption {
      type = lib.types.str;
      default = cfg.url;
      description = "URL to probe";
    };
    interval = lib.mkOption {
      type = lib.types.int;
      default = 30;
      description = "Interval in seconds";
    };
  };
  config = lib.mkIf cfg.enable {
    systemd.services.pinger = {
      description = "Pinger";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.curl}/bin/curl --fail --silent --show-error ${cfg.url}";
      };
    };
    systemd.timers.pinger = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        Unit = "pinger.service";
        OnUnitActiveSec = "${toString cfg.interval}s";
      };
    };
  };
}
```

The evaluation error includes:

```
… while evaluating the option `services.pinger.url':
error: infinite recursion encountered
```

Intended behavior:
- `services.pinger.enable` is an enable option defaulting to false.
- `services.pinger.url` is a string option that defaults to `"https://example.com/health"` and can be overridden by the user.
- `services.pinger.interval` is an integer option defaulting to 30.
- When enabled, the module defines `systemd.services.pinger` (description `"Pinger"`, wanted by `"multi-user.target"`, `Type = "oneshot"`, and `ExecStart` running `${pkgs.curl}/bin/curl` with `--fail --silent --show-error` followed by the configured URL) and `systemd.timers.pinger` (wanted by `"timers.target"`, `Unit = "pinger.service"`, and `OnUnitActiveSec = "${toString cfg.interval}s"`).

Fix the infinite recursion without changing the intended behavior. Output only the complete corrected contents of `fixed.nix` and nothing else.
