{
  config,
  lib,
  inputs,
  ...
}:

{
  # Every desktop module is imported on every host; each gates on myOptions.desktop, so the enum picks one at eval time.
  imports = [
    ./hypr-de/hyprland.nix
    ./cosmic.nix
    ./sddm.nix
    ./plymouth.nix
  ];

  options.myOptions.desktop.environment = lib.mkOption {
    type = lib.types.enum [
      "hyprland"
      "cosmic"
      "none"
    ];
    # A new host gets Hyprland unless it sets desktop to cosmic or none.
    default = "hyprland";
    description = "Desktop environment to install.";
  };
}
