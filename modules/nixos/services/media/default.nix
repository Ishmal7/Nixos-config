{
  config,
  lib,
  pkgs,
  ...
}@args:

let
  cfg = config.mySystem.media;
in
{
  options.mySystem.media = {
    # Defaults to false, so importing this folder on a host enables nothing until the option is set.
    enable = lib.mkEnableOption "NUC media stack";

    # Single source of truth for paths; transmission, shelfmark, and the CIFS mount all derive from this.
    mediaRoot = lib.mkOption {
      type = lib.types.str;
      default = "/mnt/truenas/media";
      description = "Root path of the TrueNAS media share.";
    };
  };

  # The six submodules called below must remain config-only: only their
  # `config` attribute is consumed here. Declare options in this file, not in
  # those submodules, or they will be silently ignored.
  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        assertions = [
          {
            assertion = config.mySystem.nas.enable;
            message = "mySystem.media requires mySystem.nas.enable.";
          }
        ];
      }
      (import ./secrets.nix args).config
      (import ./vpn.nix args).config
      (import ./transmission.nix args).config
      (import ./proxy.nix args).config
      (import ./arr.nix args).config
      (import ./shelfmark.nix args).config
    ]
  );
}
