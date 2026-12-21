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
      description = "user";
    };
    group = lib.mkOption {
      type = lib.types.str;
      default = "appdata";
      description = "group";
    };
    directory = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/appdata";
      description = "dir";
    };
    mode = lib.mkOption {
      type = lib.types.str;
      default = "0750";
      description = "mode";
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.${cfg.user} = {
      isSystemUser = true;
      inherit (cfg) group;
      home = cfg.directory;
      createHome = true;
    };
    systemd.tmpfiles.rules = [
      "d ${cfg.directory} ${cfg.mode} ${cfg.user} ${cfg.group} -"
    ];
  };
}
