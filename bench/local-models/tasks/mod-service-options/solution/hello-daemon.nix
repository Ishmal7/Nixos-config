{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.helloDaemon;
in
{
  options.services.helloDaemon = {
    enable = lib.mkEnableOption "hello daemon";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.hello;
      description = "Package providing the daemon";
    };
    listenAddress = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Address to listen on";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Port to listen on";
    };
    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Extra command line arguments";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.hello-daemon = {
      description = "Hello daemon";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      serviceConfig = {
        Restart = "on-failure";
        DynamicUser = true;
        ExecStart = lib.concatStringsSep " " (
          [
            (lib.getExe cfg.package)
            "--listen"
            "${cfg.listenAddress}:${toString cfg.port}"
          ]
          ++ map lib.escapeShellArg cfg.extraArgs
        );
      };
    };
  };
}
