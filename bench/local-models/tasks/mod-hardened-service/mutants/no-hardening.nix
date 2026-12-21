{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.fetchFeed;
in
{
  options.services.fetchFeed = {
    enable = lib.mkEnableOption "feed fetcher";
    url = lib.mkOption {
      type = lib.types.str;
      description = "url";
    };
    outputDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/fetchfeed";
      description = "dir";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.fetch-feed = {
      description = "Fetch feed";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.curl}/bin/curl --fail --silent --show-error --output ${cfg.outputDir}/feed.xml ${cfg.url}";
        DynamicUser = true;
        StateDirectory = "fetchfeed";
        ReadWritePaths = [ cfg.outputDir ];
        ProtectSystem = "strict";
      };
    };
  };
}
