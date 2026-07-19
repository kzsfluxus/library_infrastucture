{
  description = "Városi könyvtári hálózat – deklaratív NixOS infrastruktúra (40 fiók, kioszkok, szerverek)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, sops-nix, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # Fiók-adatbázis: minden fiók (subnet, gépszám, stb.) egy helyen.
      branches = import ./lib/branches.nix;

      mkHost = import ./lib/mkHost.nix {
        inherit nixpkgs sops-nix system;
      };

      # ---- Központi (datacenter) hostok --------------------------------
      dcHosts = {
        dc-koha01       = mkHost { module = ./hosts/dc/dc-koha01.nix; };
        dc-keycloak01   = mkHost { module = ./hosts/dc/dc-keycloak01.nix; };
        dc-nextcloud01  = mkHost { module = ./hosts/dc/dc-nextcloud01.nix; };
        dc-monitoring01 = mkHost { module = ./hosts/dc/dc-monitoring01.nix; };
        dc-backup01     = mkHost { module = ./hosts/dc/dc-backup01.nix; };
        dc-nixcache01   = mkHost { module = ./hosts/dc/dc-nixcache01.nix; };
        dc-vpnhub01     = mkHost { module = ./hosts/dc/dc-vpnhub01.nix; };
        # FIGYELEM: FreeIPA *szerver* nem NixOS-en fut (nincs csomagolva),
        # hanem AlmaLinux VM-en – lásd docs/freeipa-szerver.md.
      };

      # ---- Fiók hostok: generálva a lib/branches.nix alapján -----------
      # Fiókonként: 1 router, N publikus terminál, M staff gép.
      mkBranchHosts = branch:
        let
          inherit (branch) id name publicTerminals staffWorkstations;
          pad = nixpkgs.lib.fixedWidthNumber 2 id;
          router = {
            "branch${pad}-router" = mkHost {
              module = ./hosts/branches/router.nix;
              extraModules = [{ library.branch = branch; }];
            };
          };
          publics = nixpkgs.lib.listToAttrs (map (n: {
            name = "branch${pad}-public${nixpkgs.lib.fixedWidthNumber 2 n}";
            value = mkHost {
              module = ./hosts/branches/public.nix;
              extraModules = [{
                library.branch = branch;
                library.machineIndex = n;
              }];
            };
          }) (nixpkgs.lib.range 1 publicTerminals));
          staffs = nixpkgs.lib.listToAttrs (map (n: {
            name = "branch${pad}-staff${nixpkgs.lib.fixedWidthNumber 2 n}";
            value = mkHost {
              module = ./hosts/branches/staff.nix;
              extraModules = [{
                library.branch = branch;
                library.machineIndex = n;
              }];
            };
          }) (nixpkgs.lib.range 1 staffWorkstations));
        in router // publics // staffs;

      branchHosts =
        nixpkgs.lib.foldl' (acc: b: acc // mkBranchHosts b) { } branches;
    in
    {
      nixosConfigurations = dcHosts // branchHosts;

      # `nix flake check` — minden host buildjének ellenőrzése CI-ból.
      checks.${system} = nixpkgs.lib.mapAttrs
        (_: cfg: cfg.config.system.build.toplevel)
        (dcHosts // branchHosts);

      # Fejlesztői shell: deploy és admin eszközök.
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          sops
          age
          wireguard-tools
          nixos-rebuild
          jq
        ];
      };

      # Kényelmi kimenet: fióklista JSON-ban (scriptek, dashboardok).
      packages.${system}.branch-inventory = pkgs.writeText "branches.json"
        (builtins.toJSON branches);
    };
}
