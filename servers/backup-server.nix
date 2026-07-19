# Központi Borg backup fogadó szerver + offsite replikáció (3-2-1 harmadik lába).
#
# Minden kliens SSH host-kulcsával azonosítja magát, és CSAK a saját
# repójába írhat (borg serve --restrict-to-path) – egy kompromittált
# szerver nem tudja más gépek mentéseit törölni.
{ config, lib, pkgs, ... }:

let
  # A mentendő hostok listája; a kulcsokat a bootstrap során kell ide felvenni.
  clients = [
    { host = "dc-koha01";      key = "ssh-ed25519 AAAA_REPLACE_dc-koha01"; }
    { host = "dc-keycloak01";  key = "ssh-ed25519 AAAA_REPLACE_dc-keycloak01"; }
    { host = "dc-nextcloud01"; key = "ssh-ed25519 AAAA_REPLACE_dc-nextcloud01"; }
  ];
in
{
  users.users.borg = {
    isSystemUser = true;
    group = "borg";
    home = "/backups";
    createHome = true;
    shell = pkgs.bash;
    openssh.authorizedKeys.keys = map (c:
      ''command="${pkgs.borgbackup}/bin/borg serve --restrict-to-path /backups/${c.host}",restrict ${c.key}''
    ) clients;
  };
  users.groups.borg = { };

  environment.systemPackages = [ pkgs.borgbackup ];

  # ---- Offsite replikáció: a teljes /backups rsync-je éjjelente ------
  # Célpont: bérelt storage box vagy másik telephely (SSH).
  systemd.services.offsite-sync = {
    script = ''
      ${pkgs.rsync}/bin/rsync -a --delete-after \
        -e "${pkgs.openssh}/bin/ssh -i /etc/ssh/ssh_host_ed25519_key" \
        /backups/ offsite@offsite.example.org:/library-backups/
    '';
    serviceConfig = {
      Type = "oneshot";
      User = "borg";
    };
  };
  systemd.timers.offsite-sync = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 05:00:00";
      RandomizedDelaySec = "30m";
    };
  };

  # Mentés-integritás ellenőrzés hetente (borg check a repókon).
  systemd.services.borg-verify = {
    script = ''
      for repo in /backups/*/*; do
        [ -d "$repo" ] || continue
        echo "Ellenőrzés: $repo"
        ${pkgs.borgbackup}/bin/borg check --repository-only "$repo" || \
          echo "HIBA: $repo integritás-ellenőrzés sikertelen" >&2
      done
    '';
    serviceConfig = { Type = "oneshot"; User = "borg"; };
  };
  systemd.timers.borg-verify = {
    wantedBy = [ "timers.target" ];
    timerConfig.OnCalendar = "Sun 06:00";
  };
}
