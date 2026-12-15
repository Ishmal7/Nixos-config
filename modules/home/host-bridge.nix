{ lib, osConfig, ... }:

let
  environment = osConfig.mySystem.desktop.environment;
  # A host may not include the admin user; the secret then does not exist.
  githubKey = osConfig.sops.secrets.github.path or null;
in
{
  # The only Home Manager file that reads the host. Every value is mkDefault so a
  # user profile can override what the host selected.
  myUser.desktop = {
    enable = lib.mkDefault (environment != "none");
    hyprland.enable = lib.mkDefault (environment == "hyprland");
    noctalia.enable = lib.mkDefault (environment == "hyprland");
  };

  # Phase 6a: these are host-level secrets owned by the user. Phase 6b moves the
  # declarations into the user's Home Manager sops profile.
  myUser.git.signingKeyFile = lib.mkDefault githubKey;
  myUser.ssh.githubIdentityFile = lib.mkDefault githubKey;
}
