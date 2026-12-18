args:

(import ../mkUser.nix {
  name = "james";
  # must match the CIFS uid in nas.nix and existing file ownership
  uid = 1000;
  description = "James";
  extraGroups = [
    "networkmanager"
    "wheel"
  ];
  home = ./home.nix;
  #authorizedKeys = [ "" ];
})
  args
