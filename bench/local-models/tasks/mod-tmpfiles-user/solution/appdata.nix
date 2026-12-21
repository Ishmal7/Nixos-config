{ config, lib, ... }:

let
  cfg = config.services.appData;
in
{
  options.services.appData = {
    enable = lib.mkEnableOption "app data directory";
    user = lib.mkOption {
      type = lib.types.str;
      default = "appdata";
      description = "System user that owns the data directory";
    };
    group = lib.mkOption {
      type = lib.types.str;
      default = "appdata";
      description = "System group that owns the data directory";
    };
    directory = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/appdata";
      description = "Data directory to create";
    };
    mode = lib.mkOption {
      type = lib.types.str;
      default = "0750";
      description = "Permissions for the data directory";
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.${cfg.user} = {
      isSystemUser = true;
      inherit (cfg) group;
      home = cfg.directory;
      createHome = true;
    };
    users.groups.${cfg.group} = { };
    systemd.tmpfiles.rules = [
      "d ${cfg.directory} ${cfg.mode} ${cfg.user} ${cfg.group} -"
    ];
  };
}
