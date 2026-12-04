{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/core/default.nix
    ../../modules/hardware/default.nix
    ../../modules/services/default.nix
    ../../modules/desktop/default.nix
  ];

  fileSystems."/mnt/DATA" = {
    device = "/dev/disk/by-uuid/3CFA8066FA801DF0";
    fsType = "ntfs";
    options = [
      "defaults"
      # Keeps boot working when the Windows NTFS partition is absent or dirty.
      "nofail"
    ];
  };

  system.stateVersion = "26.11";

  # Toggle settings
  myOptions = {
    desktop = "hyprland";
    packages.apps = true;
    # Pulls in Steam, gamemode, and 32-bit graphics from services/steam.nix.
    gaming.enable = true;
    hardware.nvidia = {
      enable = true;
      # 580 is the last branch supporting Pascal (MX250); newer branches drop the GPU.
      driver = "legacy_580";
      # Open modules need Turing or newer; the MX250 is Pascal, so the proprietary module is required.
      open = false;
    };
    hardware.displaylink.enable = true;
  };
}
