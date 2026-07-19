# Könyvtárosi munkaállomás: FreeIPA login, Koha staff (böngészőben),
# irodai csomag, szkenner, nyomtatás, Nextcloud kliens.
{ config, lib, pkgs, ... }:

{
  imports = [
    ./base-desktop.nix
    ../modules/freeipa-client.nix
  ];

  environment.systemPackages = with pkgs; [
    firefox
    libreoffice-fresh
    hunspellDicts.hu-hu       # magyar helyesírás a LibreOffice-hoz
    thunderbird
    simple-scan
    evince
    nextcloud-client
    vlc
  ];

  # Nextcloud kliens autostart minden felhasználónak.
  environment.etc."xdg/autostart/nextcloud-client.desktop".source =
    "${pkgs.nextcloud-client}/share/applications/com.nextcloud.desktopclient.nextcloud.desktop";

  # Nyomtatás + hálózati nyomtató-felderítés.
  services.printing = {
    enable = true;
    drivers = with pkgs; [ gutenprint hplip ];
  };
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };

  # Szkenner támogatás.
  hardware.sane.enable = true;

  # Firefox: Koha staff a kezdőlap, SSO (Kerberos) engedélyezve.
  programs.firefox = {
    enable = true;
    policies = {
      Homepage.URL = "https://koha-staff.${config.library.domain}";
      Preferences = {
        # Kerberos SSO a belső domainre – jelszó nélküli belépés Koha/Nextcloudba.
        "network.negotiate-auth.trusted-uris" = ".${config.library.domain}";
      };
    };
  };
}
