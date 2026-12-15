{ ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  system.stateVersion = "26.11";

  # Toggle settings
  mySystem = {
    desktop.environment = "none";
    # The server still installs the full desktop app set because the default is on; set false to slim it.
    packages.apps = true;
    media.enable = true;
    # Explicit: the NUC has no dGPU, so no NVIDIA modules or PRIME wiring.
    hardware.nvidia.enable = false;
    hardware.displaylink.enable = true;
  };
}
