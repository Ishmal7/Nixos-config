{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.backupPaths;
in
{
  options.services.backupPaths = {
    enable = lib.mkEnableOption "backup paths";
    paths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Paths";
    };
    schedule = lib.mkOption {
      type = lib.types.str;
      default = "daily";
      description = "Schedule";
    };
  };
  config = lib.mkIf cfg.enable {
    systemd.services.backup-paths = {
      description = "Backup paths";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.concatStringsSep " " (
          [
            "${pkgs.restic}/bin/restic"
            "backup"
          ]
          ++ map lib.escapeShellArg cfg.paths
        );
      };
    };
    systemd.timers.backup-paths = {
      wantedBy = [ "multi-user.target" ];
      timerConfig = {
        OnCalendar = cfg.schedule;
        Persistent = true;
      };
    };
  };
}
