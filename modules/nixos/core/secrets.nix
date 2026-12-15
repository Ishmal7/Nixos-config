{ config, pkgs, ... }:

{
  # Ensure sops knows where your master encrypted file is
  sops = {
    # Fallback file for secrets that do not set sopsFile; a per-secret sopsFile overrides it.
    defaultSopsFile = ../../../secrets/Nas.yaml;
    defaultSopsFormat = "yaml";
    # The host SSH key doubles as the age identity, so any machine holding it can decrypt every secret encrypted to it.
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  };

  # Truenas SMB SHare
  sops.secrets.truenas_smb = {
    mode = "0600";
  };

  # Sops Github Secret
  sops.secrets.github = {
    sopsFile = ../../../secrets/github.yaml;
    key = "github_key";
    # Git signing runs as james, so the key must be user-readable; root-only would break commits.
    owner = "james";
    mode = "400";
  };

  #Nord Accout Secret
  # Holds the NordLynx WireGuard private key, not a Nord account token; vpn.nix reads it as privateKeyFile.
  sops.secrets.nord_token = {
    sopsFile = ../../../secrets/nord.yaml;
    mode = "0600";
  };

  # Bearer token for the Proxmox MCP server. OpenCode reads it at runtime via
  # the {file:...} substitution; the token itself never enters the Nix store.
  sops.secrets.proxmox_mcp_token = {
    sopsFile = ../../../secrets/proxmox.yaml;
    owner = "james";
    mode = "0400";
  };
}
