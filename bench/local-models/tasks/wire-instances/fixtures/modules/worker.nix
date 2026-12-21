{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.workers;
in
{
  options.services.workers = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule (
        { name, ... }: {
          options = {
            enable = lib.mkEnableOption "worker instance";
            message = lib.mkOption {
              type = lib.types.str;
              default = name;
              description = "Message passed to the worker";
            };
            priority = lib.mkOption {
              type = lib.types.int;
              default = 10;
              description = "Scheduling priority";
            };
          };
        }
      )
    );
    default = { };
    description = "Worker instances";
  };
  config = lib.mkIf (cfg != { }) {
    systemd.services = lib.mapAttrs' (
      name: w:
      lib.nameValuePair "worker-${name}" (
        lib.mkIf w.enable {
          description = "Worker ${name}";
          wantedBy = [ "multi-user.target" ];
          serviceConfig = {
            Type = "oneshot";
            ExecStart = "${pkgs.hello}/bin/hello";
            Environment = [
              "MESSAGE=${w.message}"
              "PRIORITY=${toString w.priority}"
            ];
          };
        }
      )
    ) cfg;
  };
}
