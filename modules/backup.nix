# Borg backup kliens – 3-2-1 stratégia első lába (napi mentés a
# dc-backup01-re). Az offsite replikációt a backup szerver végzi.
#
# Használat egy szerver-modulban:
#   library.backupJobs.koha = {
#     paths = [ "/var/backup/koha" ];
#     preHook = "mysqldump ... > /var/backup/koha/dump.sql";
#   };
{ config, lib, ... }:

let
  cfg = config.library.backupJobs;
in
{
  options.library.backupJobs = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      options = {
        paths = lib.mkOption { type = lib.types.listOf lib.types.str; };
        preHook = lib.mkOption { type = lib.types.lines; default = ""; };
      };
    });
    default = { };
    description = "Egyszerűsített Borg job-definíciók.";
  };

  config = lib.mkIf (cfg != { }) {
    sops.secrets."borg/passphrase" = { };

    services.borgbackup.jobs = lib.mapAttrs (name: job: {
      inherit (job) paths preHook;
      repo = "borg@dc-backup01.${config.library.domain}:/backups/${config.networking.hostName}/${name}";
      encryption = {
        mode = "repokey-blake2";
        passCommand = "cat ${config.sops.secrets."borg/passphrase".path}";
      };
      environment.BORG_RSH = "ssh -i /etc/ssh/ssh_host_ed25519_key";
      startAt = "daily";
      prune.keep = {
        daily = 7;
        weekly = 4;
        monthly = 6;
      };
      compression = "auto,zstd";
    }) cfg;
  };
}
