{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/core/default.nix
    ../../modules/hardware/default.nix
    ../../modules/services/default.nix
    ../../modules/desktop/default.nix
  ];

  system.stateVersion = "26.11";

  # Toggle settings
  myOptions = {
    desktop = "cosmic";
    # The server still installs the full desktop app set because the default is on; set false to slim it.
    packages.apps = true;
    media.enable = true;
    # Explicit: the NUC has no dGPU, so no NVIDIA modules or PRIME wiring.
    hardware.nvidia.enable = false;
    hardware.displaylink.enable = true;
  };
}
