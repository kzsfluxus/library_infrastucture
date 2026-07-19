# Vezetői / adminisztratív munkaállomás: dashboardok, riportok, dokumentumtár.
{ config, lib, pkgs, ... }:

{
  imports = [
    ./base-desktop.nix
    ../modules/freeipa-client.nix
  ];

  environment.systemPackages = with pkgs; [
    firefox
    libreoffice-fresh
    hunspellDicts.hu-hu
    thunderbird
    evince
    nextcloud-client
  ];

  services.printing.enable = true;

  programs.firefox = {
    enable = true;
    policies = {
      # Grafana dashboardok + Koha riportok gyorsindítói.
      Bookmarks = [
        {
          Title = "Grafana – hálózati áttekintés";
          URL = "https://monitoring.${config.library.domain}";
          Placement = "toolbar";
        }
        {
          Title = "Koha riportok";
          URL = "https://koha-staff.${config.library.domain}/cgi-bin/koha/reports/reports-home.pl";
          Placement = "toolbar";
        }
        {
          Title = "Nextcloud";
          URL = "https://cloud.${config.library.domain}";
          Placement = "toolbar";
        }
      ];
      Preferences."network.negotiate-auth.trusted-uris" = ".${config.library.domain}";
    };
  };
}
