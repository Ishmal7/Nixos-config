{ config, lib, ...}:

# Host settings
# mySystem.apps.forgejo = {
#   enable = true;
#   stateDir = "/var/lib/forgejo";
#   address = "127.0.0.1";
#   port = 3000;
#   domain = "forgjo.kearnslab.com";
#   openFirewall = false;
#   allowedRegistration = false;
# };

let
  inherit (lib) mkIf mkOption types optionals mkEnableOption;
  cfg = config.mySystem.apps.forgejo;
in
{
  options.mySystem.apps.forgejo = {
    enable = lib.mkEnableOption "forgejo";

    stateDir = mkOption {
      type = types.str;
      default = "/var/lib/forgejo";
      description = "Where data is stored";
    };

    address = mkOption {
      type = types.str;
      default = "127.0.0.1";
      description = "listening address"; #use 0.0.0.0 for remote address
    };

    port = mkOption {
      type = types.port;
      default = 3000;
      description = "Listening port";
    };

    domain = mkOption {
      type = types.str;
      default = "forgjo.kearnslab.com";
      description = "name in caddy";
    };

    openFirewall = mkOption {
      type = types.bool;
      default = false;
      description = "opens port in firewall";
    };

    ### Options to configure settings in Forgejo itself
    allowedRegistration = mkOption {
      type = types.bool;
      default = false;
      description = "allow people to sign up";
    };
  };

  config = mkIf cfg.enable {
    services.forgejo = {
      enable = true;
      lfs.enable = true;
      
      settings = {
        server = {
          DOMAIN = cfg.domain;
                    # The address shown in links. Use https once TLS is set up.
            #ROOT_URL = "https://${cfg.domain}/";
          HTTP_ADDR = cfg.address;
          HTTP_PORT = cfg.port;
        };

        # "!" means "not": allowing registration = not disabled
        service.DISABLE_REGISTRATION = !cfg.allowedRegistration;
      };
    };
      
    # Adds the port only if openFirewall is true, otherwise an empty list
    networking.firewall.allowedTCPPorts = optionals cfg.openFirewall [ cfg.port ];

    # Encrypted backups, created only if a repository is set
   # services.restic.backups.forgejo = mkIf (cfg.backupRepository != null) {
   #   repository = cfg.backupRepository;
      # File on the server holding the backup password (not in Git)
   #   passwordFile = "/var/lib/secrets/restic-forgejo";
   #   initialize = true; # create the repository on first run

      # What to back up: repositories, SQLite database and uploads
   #   paths = [ config.services.forgejo.stateDir ];

      # Stop Forgejo during the backup so the files are consistent
   #   backupPrepareCommand = "${systemctl} stop forgejo.service";
   #   backupCleanupCommand = "${systemctl} start forgejo.service";

   #   timerConfig = {
   #    OnCalendar = "03:00"; # every day at 3 am
   #    Persistent = true;    # run at next boot if the machine was off
   #   };
   # };
  };
}


