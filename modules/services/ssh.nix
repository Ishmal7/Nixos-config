{ config, pkgs, ... }:

{
  services.openssh = {
    enable = true;
    settings = {
      # Blocks root SSH; the only remote admin path is a normal wheel user.
      PermitRootLogin = "no";
      # Password auth is still enabled; uncomment to require keys, otherwise james is open to brute force.
      #PasswordAuthentication = false;
    };
  };
}
