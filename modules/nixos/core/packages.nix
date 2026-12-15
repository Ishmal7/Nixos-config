{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.mySystem.packages;
in
{
  options.mySystem.packages = {
    # Both toggles default on, so a new host installs the full desktop app set unless it overrides packages.apps.
    utilities = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };
    apps = lib.mkOption {
      type = lib.types.bool;
      default = config.mySystem.desktop.environment != "none";
      defaultText = lib.literalExpression ''config.mySystem.desktop.environment != "none"'';
      description = "Install the GUI application set.";
    };
  };

  config.environment.systemPackages =
    lib.optionals (cfg.utilities) [
      # CLI for creating and decrypting sops files; the host age identity lives at /etc/ssh/ssh_host_ed25519_key.
      pkgs.age
      pkgs.bat
      pkgs.btop
      # Required by services/nas.nix; without it the CIFS mounts fail at activation, not at build.
      pkgs.cifs-utils
      pkgs.curl
      pkgs.fastfetch
      pkgs.git
      pkgs.pciutils
      pkgs.p7zip
      pkgs.sops
      pkgs.tldr
      pkgs.tmux
      pkgs.tree
      pkgs.unzip
      pkgs.upower
      pkgs.wget
    ]
    ++ lib.optionals (cfg.apps) [
      pkgs.alacritty
      pkgs.firefox
      pkgs.libreoffice
      pkgs.obsidian
      pkgs.quickshell
      pkgs.starship
      pkgs.tela-icon-theme
      pkgs.thunar
      pkgs.vlc
      pkgs.vscode
      pkgs.yazi
    ];
}
