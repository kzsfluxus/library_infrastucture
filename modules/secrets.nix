# Titokkezelés sops-nix-szel.
#
# A koncepció-dokumentum /run/secrets/* fájlokra hivatkozik – ezt a sops-nix
# biztosítja: a titkok age-kulccsal titkosítva a Git repóban vannak
# (secrets/*.yaml), és boot-kor kerülnek visszafejtve a /run/secrets alá.
#
# Gépenkénti age kulcs: az SSH host kulcsból derivált
# (ssh-to-age), így új gép felvételekor csak a .sops.yaml-t kell bővíteni
# és `sops updatekeys`-t futtatni.
{ config, lib, ... }:

{
  sops = {
    # Alapértelmezett titokfájl; hostonként felülírható.
    defaultSopsFile = ../secrets/common.yaml;
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  };
}
