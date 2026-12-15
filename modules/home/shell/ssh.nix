{ config, lib, ... }:

let
  inherit (lib) mkOption types;
  cfg = config.myUser.ssh;
in
{
  options.myUser.ssh.githubIdentityFile = mkOption {
    type = types.nullOr types.str;
    default = null;
    description = "Private key used for git@github.com. The host block is omitted when null.";
  };

  config = lib.mkMerge [
    {
      services.ssh-agent.enable = true;

      programs.ssh = {
        enable = true;
        # Drops Home Manager's implicit host block so only the explicit entries below apply.
        enableDefaultConfig = false;

        settings."*" = {
          AddKeysToAgent = "yes";
          Compression = false;
          # No connection sharing, so each ssh invocation is independent.
          ControlMaster = "no";
          ControlPath = "~/.ssh/master-%r@%n:%p";
          ControlPersist = "no";
          # Remote hosts cannot borrow the local agent; safer when hopping through untrusted machines.
          ForwardAgent = false;
          HashKnownHosts = false;
          ServerAliveCountMax = 3;
          ServerAliveInterval = 0;
          UserKnownHostsFile = "~/.ssh/known_hosts";
        };
      };
    }

    (lib.mkIf (cfg.githubIdentityFile != null) {
      programs.ssh.settings."github.com" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = cfg.githubIdentityFile;
        IdentitiesOnly = "yes";
      };
    })
  ];
}
