{
  config,
  lib,
  ...
}:

{
  # Every desktop module is imported on every host; each gates on mySystem.desktop, so the enum picks one at eval time.
  imports = [
    ./hyprland.nix
    ./cosmic.nix
    ./sddm.nix
    ./plymouth.nix
  ];

  options.mySystem.desktop.environment = lib.mkOption {
    type = lib.types.enum [
      "hyprland"
      "cosmic"
      "none"
    ];
    # A new host gets no desktop unless it opts in.
    default = "none";
    description = "Desktop environment to install.";
  };
}
