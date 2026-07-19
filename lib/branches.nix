# Fiókkönyvtár-nyilvántartás – az EGYETLEN hely, ahol új fiókot fel kell venni.
#
# Ebből generálódik:
#   - a hub WireGuard peer-listája        (modules/vpn-hub.nix)
#   - a fiók routerek spoke konfigurációja (hosts/branches/router.nix)
#   - az összes branchNN-publicNN / branchNN-staffNN host a flake-ben
#   - a Prometheus scrape targetek         (servers/monitoring.nix)
#
# IP-séma (a koncepció-dokumentum szerint):
#   10.10.0.0/16   VPN tartomány, hub = 10.10.0.1
#   10.10.<id>.0/24  fiók LAN; router = .1, publikus gépek = .11+, staff = .51+
#
# A wgPublicKey mezőt a scripts/new-branch.sh tölti ki
# (a privát kulcs sops-szal titkosítva kerül a secrets/ alá).
#
# Új fiók felvétele: scripts/new-branch.sh <id> "<név>" – kézzel ne szerkeszd,
# csak ha tudod, mit csinálsz.

let
  mkBranch = id: name: extra: {
    inherit id name;
    subnet = "10.10.${toString id}.0/24";
    routerIp = "10.10.${toString id}.1";
    publicTerminals = extra.publicTerminals or 3;
    staffWorkstations = extra.staffWorkstations or 1;
    wgPublicKey = extra.wgPublicKey or "PLACEHOLDER_RUN_new-branch.sh=";
  };
in
[
  # Pilot fiók – elsőként migrálandó (koncepció 3. fázis)
  (mkBranch 1 "Központi Könyvtár" {
    publicTerminals = 8;
    staffWorkstations = 4;
  })
  (mkBranch 2 "Déli Fiókkönyvtár" { publicTerminals = 4; staffWorkstations = 2; })
  (mkBranch 3 "Északi Fiókkönyvtár" { })

  # --- A többi fiók (4–40) a bevezetés ütemében kerül ide -------------
  # A scripts/new-branch.sh generálja az itt következő bejegyzéseket:
  #
  # (mkBranch 4 "…" { wgPublicKey = "…"; })
]
