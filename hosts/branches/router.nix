# Fiók router – sablon MINDEN fiókhoz. A konkrét fiók adatait a flake
# injektálja (library.branch), a lib/branches.nix alapján.
# Kis fizikai gép (pl. mini PC két NIC-kel): WAN + fiók LAN, WireGuard spoke.
{ config, lib, pkgs, ... }:

let
  b = config.library.branch;
  pad = lib.fixedWidthNumber 2 b.id;
in
{
  imports = [ ../../modules/vpn-spoke.nix ];

  networking.hostName = "branch${pad}-router";
  networking.domain = config.library.domain;

  # LAN interfész – a fiók belső hálózata (DHCP szerver a klienseknek).
  networking.interfaces.lan.ipv4.addresses = [{
    address = b.routerIp;
    prefixLength = 24;
  }];

  services.kea.dhcp4 = {
    enable = true;
    settings = {
      interfaces-config.interfaces = [ "lan" ];
      subnet4 = [{
        id = b.id;
        subnet = b.subnet;
        pools = [{ pool = "10.10.${toString b.id}.100 - 10.10.${toString b.id}.199"; }];
        option-data = [
          { name = "routers"; data = b.routerIp; }
          # DNS a központból (FreeIPA integrált DNS).
          { name = "domain-name-servers"; data = "10.0.0.11, 10.0.0.12"; }
          { name = "domain-name"; data = config.library.domain; }
        ];
      }];
    };
  };

  # NAT a fiók LAN internetforgalmához (a helyi ISP kapcsolaton).
  networking.nat = {
    enable = true;
    internalInterfaces = [ "lan" ];
    externalInterface = "wan";
  };

  # A kliensgépek fix IP-t a DHCP reservation-ből kapnak; a public/staff
  # profilok DHCP-vel mennek, a hostname azonosít.
}
