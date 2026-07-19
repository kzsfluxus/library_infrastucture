# Közös desktop-alap minden kliens szerepkörhöz (kioszk, könyvtáros, stb.).
{ config, lib, pkgs, ... }:

{
  services.xserver = {
    enable = true;
    xkb.layout = "hu";
  };

  # Könnyű, stabil környezet – XFCE (kevés RAM-ú publikus gépeken is fut).
  services.xserver.desktopManager.xfce.enable = true;
  services.displayManager.defaultSession = "xfce";

  # Hang (staff gépeken hasznos, kioszkon ártalmatlan).
  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  # Nyomtatás alapból ki; a szerepkör kapcsolja be, ahol kell.
  services.printing.enable = lib.mkDefault false;

  fonts.packages = with pkgs; [
    dejavu_fonts
    liberation_ttf
    noto-fonts
  ];
}
