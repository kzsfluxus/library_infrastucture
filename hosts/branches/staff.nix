# Könyvtárosi munkaállomás – sablon.
{ config, lib, ... }:

let
  b = config.library.branch;
  pad = lib.fixedWidthNumber 2 b.id;
  n = lib.fixedWidthNumber 2 config.library.machineIndex;
in
{
  imports = [
    ../dc/vm-hardware.nix     # fizikai gépnél cserélendő a generált hardware-configra
    ../../roles/librarian-desktop.nix
  ];

  networking.hostName = "branch${pad}-staff${n}";
  networking.domain = config.library.domain;
  networking.useDHCP = lib.mkDefault true;
}
