{ lib, inputs, ... }:

{
  imports = [
    inputs.vpn-confinement.nixosModules.default
    ./secrets.nix
    ./vpn.nix
    ./transmission.nix
    ./proxy.nix
    ./arr.nix
    ./shelfmark.nix
  ];

  options.myOptions.media = {
    enable = lib.mkEnableOption "NUC media stack";

    mediaRoot = lib.mkOption {
      type = lib.types.str;
      default = "/mnt/truenas/media";
      description = "Root path of the TrueNAS media share.";
    };
  };
}
