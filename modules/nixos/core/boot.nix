{ config, pkgs, ... }:
{

  #Bootloader
  boot.loader.systemd-boot.enable = true;
  # systemd-boot writes EFI boot entries here; this requires UEFI firmware and fails under BIOS/CSM.
  boot.loader.efi.canTouchEfiVariables = true;

  #for evdi display manager
  #boot.extraModulePackages = [config.boot.kernelPackages.evdi];
  #boot.kernelModules = [ "evdi" ];

  #kernel
  # Newer kernel for CometLake and DisplayLink; trades stability for hardware support and rebuilds on every kernel bump.
  boot.kernelPackages = pkgs.linuxPackages_latest;

}
