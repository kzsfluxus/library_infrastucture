# Borg backup fogadó + offsite replikáció
{ ... }:
{
  imports = [
    ./vm-hardware.nix
    ../../servers/backup-server.nix
  ];
  networking.hostName = "dc-backup01";
  networking.domain = "library.local";
}
