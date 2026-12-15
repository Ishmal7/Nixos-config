{ config, lib, ... }:

let
  cfg = config.mySystem.hardware.nvidia;
in

{
  options.mySystem.hardware.nvidia = {
    enable = lib.mkEnableOption "proprietary NVIDIA driver";

    driver = lib.mkOption {
      type = lib.types.enum [
        "stable"
        "latest"
        "legacy_580"
      ];
      default = "stable";
      description = "Driver branch, matching a name under boot.kernelPackages.nvidiaPackages.";
    };

    open = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Use the open kernel modules. Only supported on Turing (GTX 16xx / RTX 20xx) and newer.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.xserver.videoDrivers = [ "nvidia" ];

    # No prime block here, so the dGPU is not usable for offload; enabling prime.offload is a separate opt-in.
    hardware.nvidia = {
      # Enables nvidia-drm modesetting, which Wayland and PRIME both depend on.
      modesetting.enable = true;
      # Runtime D3 power-down is unreliable on Pascal Optimus laptops; enabling it can hang suspend.
      powerManagement.enable = false;
      nvidiaSettings = true;
      # Open modules need Turing or newer; the MX250 is Pascal, so hosts must leave this false.
      inherit (cfg) open;
      # Pins the branch explicitly: Pascal support ends at 580, so a kernel bump cannot silently drop the GPU.
      package = config.boot.kernelPackages.nvidiaPackages.${cfg.driver};
    };
  };
}
