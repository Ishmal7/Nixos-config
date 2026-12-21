{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.workerPair;
  workers = [
    "alpha"
    "beta"
  ];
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
    systemd.services = lib.genAttrs (map (role: "worker-${role}") workers) (serviceName: {
      description = "Worker ${lib.removePrefix "worker-" serviceName}";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe cfg.package} --role ${lib.removePrefix "worker-" serviceName}";
        Environment = [ "MESSAGE=${cfg.message}" ];
      };
    });
  };
}
