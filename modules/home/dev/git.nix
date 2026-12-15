{ config, lib, ... }:

let
  inherit (lib)
    mkEnableOption
    mkOption
    mkIf
    types
    ;
  cfg = config.myUser.git;
in
{
  options.myUser.git = {
    enable = mkEnableOption "git with SSH commit signing";

    name = mkOption {
      type = types.str;
      description = "Value for user.name in git config.";
    };

    email = mkOption {
      type = types.str;
      description = "Value for user.email in git config.";
    };

    signingKeyFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Private SSH key used to sign commits. Signing is off when null.";
    };
  };

  config = mkIf cfg.enable {
    programs.git = {
      enable = true;
      settings = {
        # Overrides git's built-in master default for new repositories.
        init.defaultBranch = "main";
        user = {
          inherit (cfg) name email;
        };
      };
    }
    // lib.optionalAttrs (cfg.signingKeyFile != null) {
      signing = {
        # Every commit is SSH-signed with the sops key; GitHub needs the matching public key registered.
        signByDefault = true;
        # SSH signing avoids a separate GPG keyring.
        format = "ssh";
        key = cfg.signingKeyFile;
      };
    };
  };
}
