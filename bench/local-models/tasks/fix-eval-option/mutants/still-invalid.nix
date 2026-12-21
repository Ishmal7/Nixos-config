{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.cacheCleaner;
in
{
  options.services.cacheCleaner = {
    enable = lib.mkEnableOption "cache cleaner";
    directory = lib.mkOption {
      type = lib.types.str;
      default = "/var/cache/cleaner";
      description = "Cache directory";
    };
  };
  config = lib.mkIf cfg.enable {
    systemd.tmpfiles."cache-cleaner" = {
      paths = [ "d ${cfg.directory} 0755 root root -" ];
    };
    systemd.services.cache-cleaner = {
      description = "Cache cleaner";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.coreutils}/bin/true";
      };
    };
  };
}
