# Nextcloud + PostgreSQL
{ ... }:
{
  imports = [
    ./vm-hardware.nix
    ../../servers/nextcloud.nix
  ];
  networking.hostName = "dc-nextcloud01";
  networking.domain = "library.local";
}
