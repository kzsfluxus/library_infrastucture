# Keycloak SSO + PostgreSQL
{ ... }:
{
  imports = [
    ./vm-hardware.nix
    ../../servers/keycloak.nix
  ];
  networking.hostName = "dc-keycloak01";
  networking.domain = "library.local";
}
