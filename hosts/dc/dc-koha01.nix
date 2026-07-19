# Koha ILS + MariaDB
{ ... }:
{
  imports = [
    ./vm-hardware.nix
    ../../servers/koha.nix
  ];
  networking.hostName = "dc-koha01";
  networking.domain = "library.local";
}
