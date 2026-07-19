# Közös "hardware" profil a Proxmox VM-ekhez (virtio, qemu-guest-agent).
# Valós telepítésnél a nixos-generate-config kimenetével egészítendő ki
# (fileSystems, boot.loader – a bootstrap script ezt elvégzi).
{ lib, modulesPath, ... }:
{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];
  services.qemuGuest.enable = true;
  boot.loader.grub = {
    enable = true;
    device = lib.mkDefault "/dev/vda";
  };
  fileSystems."/" = lib.mkDefault {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };
}
