# Gazdasági osztály munkaállomás.
#
# A gazdasági rendszer (Kulcs-Soft / Forrás SQL / egyéb – lásd koncepció)
# jellemzően Windows-os vagy webes. Webes rendszernél elég a böngésző;
# Windows-only kliensnél két opció:
#   a) RDP a központi Windows terminálszerverre (remmina, alapból ez)
#   b) helyi Windows VM – NEM ajánlott 20-30 gépen, kerülendő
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
    remmina          # RDP kliens a gazdasági rendszerhez, ha Windows-os
  ];

  services.printing.enable = true;

  # Szigorúbb profil: USB tároló tiltva, képernyőzár kötelező.
  services.udisks2.enable = false;

  programs.xss-lock.enable = true;
  environment.etc."xdg/autostart/screen-lock.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Auto screen lock
    Exec=${pkgs.xautolock}/bin/xautolock -time 10 -locker "${pkgs.xfce.xfce4-session}/bin/xflock4"
  '';
}
