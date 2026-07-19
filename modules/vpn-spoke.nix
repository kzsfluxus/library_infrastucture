# WireGuard spoke – fiók routereken. A fiók-adatok a library.branch
# opcióból jönnek (a flake tölti ki a lib/branches.nix alapján).
{ config, lib, pkgs, ... }:

let
  b = config.library.branch;
in
{
  assertions = [{
    assertion = b != null;
    message = "vpn-spoke.nix csak fiók-hoston használható (library.branch != null).";
  }];

  networking.wireguard.interfaces.wg0 = {
    ips = [ "10.10.${toString b.id}.1/16" ];
    privateKeyFile = config.sops.secrets."wireguard/branch-private".path;

    peers = [{
      # A hub publikus kulcsa – közös titokfájlból, nem hostonként.
      publicKey = "HUB_PUBLIC_KEY_HERE=";   # scripts/init-hub-key.sh írja be
      endpoint = config.library.hubEndpoint;
      allowedIPs = [ "10.10.0.0/16" "10.0.0.0/22" ];  # VPN + szerverzónák
      persistentKeepalive = 25;
    }];
  };

  sops.secrets."wireguard/branch-private" = {
    sopsFile = ../secrets + "/branch${lib.fixedWidthNumber 2 b.id}.yaml";
  };

  # A fiók router NAT-ol és route-ol a helyi LAN felé.
  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;
  networking.firewall.trustedInterfaces = [ "wg0" ];
}
