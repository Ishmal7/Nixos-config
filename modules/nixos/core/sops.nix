{ ... }:

{
  # The host SSH key doubles as the age identity, so a machine holding it can
  # decrypt host-scoped secrets. Secret declarations live with their consumers.
  sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
}
