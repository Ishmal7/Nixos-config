{
  config,
  lib,
  pkgs,
  ...
}:

{
  # home.stateVersion is a migration anchor; bump only deliberately, since it can rewrite config formats.
  home.stateVersion = "26.11";

  # home.username and home.homeDirectory are derived from users.users.james by
  # the Home Manager NixOS module.

  # User-scoped sops: only the user age key decrypts these files. Bootstrap the
  # key once per machine at ~/.config/sops/age/keys.txt.
  sops = {
    age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";

    secrets.github_key = {
      sopsFile = ../../secrets/users/james/github.yaml;
      mode = "0400";
    };

    # Bearer token for the Proxmox MCP server. OpenCode reads it at runtime via
    # the {file:...} substitution; the token itself never enters the Nix store.
    secrets.proxmox_mcp_token = {
      sopsFile = ../../secrets/users/james/proxmox.yaml;
      mode = "0400";
    };
  };

  home.packages = lib.optionals config.myUser.desktop.enable (
    with pkgs;
    [
      deluge
      discord
      mgba
      obs-studio
      spotify
      # Installed here because programs.opencode is config-only (package = null).
      opencode-desktop
    ]
  );

  myUser = {
    git = {
      enable = true;
      name = "Ishmal7";
      email = "jkearns10012@gmail.com";
      signingKeyFile = config.sops.secrets.github_key.path;
    };

    ssh.githubIdentityFile = config.sops.secrets.github_key.path;

    starship.enable = true;
    fastfetch.enable = true;
    neovim.enable = true;

    opencode = {
      enable = true;
      # This profile talks to the LAN Ollama server; the URL is user data, not a module default.
      ollamaUrl = "http://192.168.0.156:11434/v1";
      proxmoxTokenFile = config.sops.secrets.proxmox_mcp_token.path;
    };
  };

  programs.fzf.enable = true;
  # Manages ~/.bashrc; starship's bash integration is injected into it automatically.
  programs.bash.enable = true;
}
