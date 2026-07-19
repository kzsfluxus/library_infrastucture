# Belső Nix binary cache
{ ... }:
{
  imports = [
    ./vm-hardware.nix
    ../../servers/nix-cache.nix
  ];
  networking.hostName = "dc-nixcache01";
  networking.domain = "library.local";
}
