# WireGuard hub – a peer-lista NEM kézzel írt, hanem a lib/branches.nix-ből
# generálódik. Új fiók = egy bejegyzés az inventoryban, a hub configja
# automatikusan bővül.
#
# Megjegyzés (koncepció-doksi "SD-WAN" fejezete): 40 NAT-olt fiók felett
# érdemes Headscale-re váltani – lásd docs/headscale-alternativa.md.
{ config, lib, pkgs, ... }:

let
  branches = import ../lib/branches.nix;
in
{
  networking.wireguard.interfaces.wg0 = {
    ips = [ "10.10.0.1/16" ];
    listenPort = 51820;
    privateKeyFile = config.sops.secrets."wireguard/hub-private".path;

    peers = map (b: {
      publicKey = b.wgPublicKey;
      allowedIPs = [ b.subnet ];
      persistentKeepalive = 25;
    }) branches;
  };

  sops.secrets."wireguard/hub-private" = {
    sopsFile = ../secrets/vpn-hub.yaml;
  };

  # A hub route-ol a fiókok és a szerverzóna között.
  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

  networking.firewall = {
    allowedUDPPorts = [ 51820 ];
    # Fiók <-> szerverzóna forgalom engedélyezése a wg0-n.
    trustedInterfaces = [ "wg0" ];
  };
}
