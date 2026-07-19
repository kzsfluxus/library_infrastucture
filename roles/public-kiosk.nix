# Publikus terminál (kioszk) szerepkör.
#
# Elvek:
#   - automatikus belépés jogosultság nélküli 'kiosk' userrel
#   - a home tmpfs-en él -> minden ÚJRAINDÍTÁSKOR garantáltan tiszta állapot
#     (erősebb garancia, mint a koncepció-doksi rm -rf megoldása)
#   - kilépéskor a munkamenet újraindul -> következő olvasó tiszta lappal indul
#   - Firefox kioszk-policyvel: nincs beállítás-mentés, nincs jelszótár
{ config, lib, pkgs, ... }:

let
  opacUrl = "https://opac.${config.library.domain}";
in
{
  imports = [ ./base-desktop.nix ];

  # ---- Automatikus belépés -------------------------------------------
  services.displayManager.autoLogin = {
    enable = true;
    user = "kiosk";
  };

  users.users.kiosk = {
    isNormalUser = true;
    description = "Publikus terminál";
    home = "/home/kiosk";
    # Nincs jelszó, nincs wheel, nincs extra csoport.
  };

  # ---- Tiszta állapot: a home tmpfs, reboot törli --------------------
  fileSystems."/home/kiosk" = {
    device = "tmpfs";
    fsType = "tmpfs";
    options = [ "size=1G" "mode=0700" "uid=kiosk" "gid=users" ];
  };

  # Éjszakai automatikus újraindítás – friss állapot + frissítések aktiválása.
  systemd.timers.nightly-reboot = {
    wantedBy = [ "timers.target" ];
    timerConfig.OnCalendar = "*-*-* 03:30:00";
  };
  systemd.services.nightly-reboot = {
    script = "systemctl reboot";
    serviceConfig.Type = "oneshot";
  };

  # ---- Szoftverkészlet – minimális ------------------------------------
  environment.systemPackages = with pkgs; [
    firefox
    evince
  ];

  # Firefox intézményi policy: zárolt, nyomtalan böngészés.
  programs.firefox = {
    enable = true;
    policies = {
      Homepage = {
        URL = opacUrl;
        StartPage = "homepage-locked";
      };
      DisableTelemetry = true;
      DisableFirefoxAccounts = true;
      DisablePocket = true;
      PasswordManagerEnabled = false;
      OfferToSaveLogins = false;
      SanitizeOnShutdown = {
        Cache = true;
        Cookies = true;
        History = true;
        Sessions = true;
        Downloads = true;
      };
      DisableProfileImport = true;
      BlockAboutConfig = true;
    };
  };

  # ---- Munkamenet-korlátozás -----------------------------------------
  # Kilépés / crash után az X session (és így a tmpfs-en kívüli állapot
  # a display managerben) automatikusan újraindul.
  services.xserver.displayManager.lightdm.enable = lib.mkDefault true;

  # A kiosk user ne tudjon VT-t váltani vagy X-et ölni, kijelző-energiagazdálkodás.

  # ---- Hálózat: csak web + belső szolgáltatások ----------------------
  networking.firewall = {
    enable = true;
    # Bejövő: semmi extra (SSH-t a common.nix engedi az üzemeltetésnek).
    # Kimenő szűrés fiók-router szinten történik (roles nem nftables-eznek
    # kimenőt, hogy a deploy SSH mindig működjön).
  };

  # USB tárolók automount tiltása – pendrive-ról ne fusson semmi.
  services.udisks2.enable = false;

  services.xserver.serverFlagsSection = ''
    Option "DontVTSwitch" "true"
    Option "DontZap"      "true"
    Option "BlankTime"    "15"
    Option "StandbyTime"  "20"
    Option "SuspendTime"  "0"
    Option "OffTime"      "30"
  '';
}
