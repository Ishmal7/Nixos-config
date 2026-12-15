{ config, lib, ... }:

let
  name = "james";
in
{
  config = lib.mkIf (lib.elem name config.mySystem.users) {
    users.users.${name} = {
      isNormalUser = true;
      # Must match the CIFS uid in nas.nix and existing file ownership; changing it orphans the NAS files.
      uid = 1000;
      description = "James";
      # truenas-* groups are added by the NAS module, not here.
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
    };

    home-manager.users.${name}.imports = [ ./home.nix ];

    # User-owned secrets stay host-level for now (phase 6a); phase 6b moves them
    # into the user's Home Manager profile once the age key is on every machine.
    sops.secrets.github = {
      sopsFile = ../../secrets/users/james/github.yaml;
      key = "github_key";
      owner = name;
      mode = "0400";
    };

    # Bearer token for the Proxmox MCP server. OpenCode reads it at runtime via
    # the {file:...} substitution; the token itself never enters the Nix store.
    sops.secrets.proxmox_mcp_token = {
      sopsFile = ../../secrets/users/james/proxmox.yaml;
      owner = name;
      mode = "0400";
    };
  };
}
