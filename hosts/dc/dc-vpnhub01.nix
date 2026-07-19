# WireGuard hub – a 40 fiók site-to-site végpontja (DMZ zóna).
{ ... }:
{
  imports = [
    ./vm-hardware.nix
    ../../modules/vpn-hub.nix
  ];
  networking.hostName = "dc-vpnhub01";
  networking.domain = "library.local";
}
