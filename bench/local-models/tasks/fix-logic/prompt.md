The following NixOS module parses and evaluates, but fails its checks:

```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.services.backupPaths;
in
{
  options.services.backupPaths = {
    enable = lib.mkEnableOption "backup paths";
    paths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "Paths to back up";
    };
    schedule = lib.mkOption {
      type = lib.types.str;
      default = "daily";
      description = "systemd OnCalendar expression";
    };
  };
  config = lib.mkIf cfg.enable {
    systemd.services.backup-paths = {
      description = "Backup paths";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.restic}/bin/restic backup " + lib.concatStringsSep " " cfg.paths;
      };
    };
    systemd.timers.backup-paths = {
      wantedBy = [ "multi-user.target" ];
      timerConfig = {
        OnCalendar = cfg.schedule;
        Persistent = false;
      };
    };
  };
}
```

Problems found by the checks:
- The timer is never started at boot because it is wanted by the wrong target.
- The timer does not catch up on missed runs after downtime.
- Paths containing spaces break the command because they are concatenated without shell escaping.

Requirements:
- `serviceConfig.ExecStart` must run `${pkgs.restic}/bin/restic backup` followed by every configured path shell-escaped.
- The timer must be `wantedBy = [ "timers.target" ]`, with `timerConfig.Persistent = true` and `timerConfig.OnCalendar = cfg.schedule`.
- Keep the options, types, defaults, service description, and `Type = "oneshot"` unchanged.

Output only the complete corrected contents of `fixed.nix` and nothing else.
