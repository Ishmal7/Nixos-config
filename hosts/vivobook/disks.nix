{ ... }:

{
  fileSystems."/mnt/DATA" = {
    device = "/dev/disk/by-uuid/3CFA8066FA801DF0";
    fsType = "ntfs";
    options = [
      "defaults"
      # Keeps boot working when the Windows NTFS partition is absent or dirty.
      "nofail"
    ];
  };
}
