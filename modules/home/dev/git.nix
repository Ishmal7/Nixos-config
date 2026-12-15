{
  config,
  pkgs,
  osConfig,
  ...
}:

{
  programs.git = {
    enable = true;
    signing = {
      # Every commit is SSH-signed with the sops key; GitHub needs the matching public key registered.
      signByDefault = true;
      # SSH signing avoids a separate GPG keyring.
      format = "ssh";
      # Sops-managed GitHub identity, so key rotation does not touch this file.
      key = osConfig.sops.secrets.github.path;
    };

    settings = {
      # Overrides git's built-in master default for new repositories.
      init.defaultBranch = "main";
      user = {
        name = "Ishmal7";
        email = "jkearns10012@gmail.com";
      };
    };
  };
}
