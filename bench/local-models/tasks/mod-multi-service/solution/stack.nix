{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.stack;
in
{
  options.services.stack = {
    enable = lib.mkEnableOption "demo stack";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.hello;
      description = "Package used by both services";
    };
    frontendPort = lib.mkOption {
      type = lib.types.port;
      default = 3000;
      description = "Frontend port";
    };
    backendPort = lib.mkOption {
      type = lib.types.port;
      default = 8000;
      description = "Backend port";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.stack-backend = {
      description = "Stack backend";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Restart = "on-failure";
        ExecStart = "${lib.getExe cfg.package} --backend ${toString cfg.backendPort}";
      };
    };

    systemd.services.stack-frontend = {
      description = "Stack frontend";
      after = [ "stack-backend.service" ];
      wants = [ "stack-backend.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Restart = "on-failure";
        ExecStart = "${lib.getExe cfg.package} --frontend ${toString cfg.frontendPort}";
      };
    };
  };
}
