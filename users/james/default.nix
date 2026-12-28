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
  authorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJgvkbyHeM1Y08EK/cTYw6qnNSalOp5G4rqDy2MdHo/W jkearns10012@gmail.com"
  ];
})
  args
