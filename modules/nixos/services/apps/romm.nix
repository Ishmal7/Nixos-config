{ config, lib, ... }:

# Host settings
# Requires mySystem.nas.enable = true (ROMs live in the TrueNAS Media share).
# mySystem.apps.romm = {
#   enable = true;
#   domain = "romm.kearnslab.com";
#   listenAddress = "127.0.0.1";
#   port = 80;
#   openFirewall = false;
#   libraryPath = "/mnt/truenas/media/Roms";
#   # environmentFile = config.sops.templates.romm_env.path;
# };

let
  inherit (lib)
    genAttrs
    mkEnableOption
    mkIf
    mkOption
    optionals
    optionalAttrs
    types
    ;

  cfg = config.mySystem.apps.romm;

  # RomM looks for its library at <dataDir>/library. This is on the smb share 
  libraryDir = "${config.services.romm.dataDir}/library";
in
{
  options.mySystem.apps.romm = {
    enable = mkEnableOption "RomM";

    domain = mkOption {
      type = types.str;
      default = "romm.kearnslab.com";
      example = "romm.kearnslab.com";
      description = "RomM https address";
    };

    listenAddress = mkOption {
      type = types.str;
      default = "127.0.0.1";
      description = "RomM listen address. Use 0.0.0.0 for network access";
    };

    port = mkOption {
      type = types.port;
      default = 80;
      description = "RomM listen port";
    };

    openFirewall = mkOption {
      type = types.bool;
      default = false;
      description = "Open the port in the firewall";
    };

    environmentFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = "File with all of the metadata provider credentials";
    };

    libraryPath = mkOption {
      type = types.str;
      default = "/mnt/truenas/media/Roms";
      description = "Path to the ROM library on the TrueNAS";
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = config.mySystem.nas.enable;
        message = "mySystem.apps.romm requires mySystem.nas.enable (ROMs live on the TrueNAS Media share)";
      }
    ];

    services.romm = {
      enable = true;
      nginx.virtualHost = cfg.domain;
      inherit (cfg) environmentFile;
      # Run as the NAS media group so RomM can read/write the SMB library.
      group = "truenas-media";
    };

    # RomM is served by nginx, so address and port are set here.
    services.nginx.virtualHosts.${cfg.domain}.listen = [
      {
        addr = cfg.listenAddress;
        inherit (cfg) port;
      }
    ];

    # Expose the NAS ROM library where RomM expects it. The source is inside the
    # existing TrueNAS Media CIFS mount, so a bind mount avoids a second SMB
    # connection and keeps RomM's config and database local.
    fileSystems.${libraryDir} = {
      device = cfg.libraryPath;
      fsType = "none";
      options = [
        "bind"
        "nofail" # network share; don't block boot
      ];
      depends = [ "/mnt/truenas/media" ];
    };

    # The services.romm tmpfiles rule would otherwise chmod/chown the mounted
    # CIFS share root on every boot
    systemd.tmpfiles.settings."10-romm".${libraryDir} = lib.mkForce { };

    # Don't start RomM without the share; allow writes through the bind mont.
    systemd.services =
      genAttrs
        (
          [
            "romm"
            "romm-worker"
            "romm-scheduler"
          ]
          ++ optionals config.services.romm.watcher.enable [ "romm-watcher" ]
        )
        (
          _:
          {
            unitConfig.RequiresMountsFor = [ libraryDir ];
            serviceConfig.ReadWritePaths = [ libraryDir ];
          }
          // optionalAttrs (cfg.environmentFile != null) {
            # A sops-rendered environmentFile must exist before RomM starts
            after = [ "sops-install-secrets.service" ];
            wants = [ "sops-install-secrets.service" ];
          }
        );

    networking.firewall.allowedTCPPorts = optionals cfg.openFirewall [ cfg.port ];
  };
}
