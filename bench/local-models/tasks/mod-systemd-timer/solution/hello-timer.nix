{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.helloTimer;
in
{
  options.services.helloTimer = {
    enable = lib.mkEnableOption "hello timer";
    message = lib.mkOption {
      type = lib.types.str;
      default = "hello";
      description = "Message to print";
    };
    schedule = lib.mkOption {
      type = lib.types.str;
      default = "daily";
      description = "systemd OnCalendar expression";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.hello-timer = {
      description = "Print hello message";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.hello}/bin/hello";
        Environment = [ "MESSAGE=${cfg.message}" ];
      };
    };

    systemd.timers.hello-timer = {
      timerConfig = {
        OnCalendar = cfg.schedule;
        Persistent = true;
      };
      wantedBy = [ "timers.target" ];
    };
  };
}
