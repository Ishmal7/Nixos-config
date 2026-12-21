{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.workerPair;
in
{
  options.services.workerPair = {
    enable = lib.mkEnableOption "worker pair";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.hello;
      description = "Package used by the workers";
    };
    withBeta = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to define the beta worker";
    };
    message = lib.mkOption {
      type = lib.types.str;
      default = "work";
      description = "Message passed to workers";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.worker-alpha = {
      description = "Worker alpha";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe cfg.package} --role alpha";
        Environment = [ "MESSAGE=${cfg.message}" ];
      };
    };

    systemd.services.worker-beta = lib.mkIf cfg.withBeta {
      description = "Worker beta";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe cfg.package} --role beta";
        Environment = [ "MESSAGE=${cfg.message}" ];
      };
    };
  };
}
