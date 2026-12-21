{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.pinger;
in
{
  options.services.pinger = {
    enable = lib.mkEnableOption "pinger";
    url = lib.mkOption {
      type = lib.types.str;
      default = "https://example.com/health";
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
