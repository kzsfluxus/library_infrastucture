# Minden gép közös alapja: lokalizáció, SSH, alapcsomagok, Nix beállítások.
{ config, lib, pkgs, ... }:

{
  # ---- Nix ------------------------------------------------------------
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    # Csak az üzemeltetői csoport buildelhet root nélkül.
    trusted-users = [ "root" "@wheel" ];
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  # ---- Lokalizáció ----------------------------------------------------
  time.timeZone = "Europe/Budapest";
  i18n.defaultLocale = "hu_HU.UTF-8";
  console.keyMap = "hu";

  # ---- SSH – csak kulcsos belépés, root csak kulccsal ----------------
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  # Üzemeltetői kulcsok – deploy user a nixos-rebuild --target-host-hoz.
  users.users.root.openssh.authorizedKeys.keys = [
    # "ssh-ed25519 AAAA... uzemeltetes@kozpont"
  ];

  # ---- Alap csomagkészlet --------------------------------------------
  environment.systemPackages = with pkgs; [
    vim
    git
    htop
    tmux
    curl
    dig
    tcpdump
    ncdu
  ];

  # ---- Tűzfal alapból BE, SSH engedve --------------------------------
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 22 ];
  };

  # ---- Belső NTP ------------------------------------------------------
  services.chrony = {
    enable = true;
    servers = [ "0.hu.pool.ntp.org" "1.hu.pool.ntp.org" ];
  };

  system.stateVersion = "24.05";
}
