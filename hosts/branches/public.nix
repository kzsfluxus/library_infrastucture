# Publikus terminál (kioszk) – sablon. A gép sorszámát (machineIndex)
# és a fiókot a flake injektálja.
{ config, lib, ... }:

let
  b = config.library.branch;
  pad = lib.fixedWidthNumber 2 b.id;
  n = lib.fixedWidthNumber 2 config.library.machineIndex;
in
{
  imports = [
    ../dc/vm-hardware.nix     # fizikai gépnél cserélendő a generált hardware-configra
    ../../roles/public-kiosk.nix
  ];

  networking.hostName = "branch${pad}-public${n}";
  networking.domain = config.library.domain;
  networking.useDHCP = lib.mkDefault true;
}
