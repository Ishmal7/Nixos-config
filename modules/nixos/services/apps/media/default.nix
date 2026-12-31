{ config, lib, ... }:

# Host settings
# mySystem.nas.enable = true;
# mySystem.media = {
#   enable = true;
#   mediaRoot = "/mnt/truenas/media";
#   secretsFile = ../../secrets/hosts/nuc/media.yaml;
#   nordSecretsFile = ../../secrets/hosts/nuc/nord.yaml;
# };

let
  inherit (lib)
    mkEnableOption
    mkOption
    mkIf
    types
    ;
  cfg = config.mySystem.media;
in
{
  imports = [
    ./vpn.nix
    ./transmission.nix
    ./proxy.nix
    ./arr.nix
    ./shelfmark.nix
  ];

  options.mySystem.media = {
    # Defaults to false, so importing this folder on a host enables nothing until the option is set.
    enable = mkEnableOption "NUC media stack";

    # Single source of truth for paths; transmission, shelfmark, and the CIFS mount all derive from this.
    mediaRoot = mkOption {
      type = types.str;
      default = "/mnt/truenas/media";
      description = "Root path of the TrueNAS media share.";
    };

    secretsFile = mkOption {
      type = types.path;
      description = "Sops file holding the media service credentials.";
    };

    nordSecretsFile = mkOption {
      type = types.path;
      description = "Sops file holding the NordLynx WireGuard private key.";
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = config.mySystem.nas.enable;
        message = "mySystem.media requires mySystem.nas.enable.";
      }
    ];
  };
}
