{
  description = "Personal NixOS flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nix-flatpak.url = "github:gmodena/nix-flatpak";
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    nix-vscode-extensions.url = "github:nix-community/nix-vscode-extensions";
    claude-desktop.url = "github:aaddrick/claude-desktop-debian";
  };

  outputs =
    inputs:
    let
      system = "x86_64-linux";
      extraPkgs = final: prev: {
        rc2nix = inputs.plasma-manager.packages.${system}.rc2nix;
      };
      # Overlay for packages that are broken in unstable
      stablePkgs =
        final: prev:
        inputs.nixpkgs.lib.getAttrs
          [
            "discord"  # Fixed in 596428
          ]
          # Imported with the host's config so that allowUnfreePredicate applies
          (
            import inputs.nixpkgs-stable {
              inherit (prev.stdenv.hostPlatform) system;
              inherit (prev) config;
            }
          );
      overlays = [
        inputs.nix-vscode-extensions.overlays.default
        inputs.claude-desktop.overlays.default
        extraPkgs
        stablePkgs
      ];
      pkgs = import inputs.nixpkgs {
        inherit system;
        inherit overlays;
      };
      mkNixosSystem =
        {
          name,
          extraSystemModules ? [ ],
          extraHomeModules ? [ ],
        }:
        inputs.nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            { nixpkgs.overlays = overlays; }
            ./hosts/${name}/system.nix
            inputs.home-manager.nixosModules.home-manager
            {
              home-manager.users.remedan = import ./hosts/${name}/user.nix;
              home-manager.sharedModules =
                import ./modules/user
                ++ [
                  inputs.nix-flatpak.homeManagerModules.nix-flatpak
                  inputs.plasma-manager.homeModules.plasma-manager
                  (import ./secrets/common.nix)
                ]
                ++ extraHomeModules;
            }
          ]
          ++ import ./modules/system
          ++ extraSystemModules;
        };
    in
    {
      formatter.${system} = pkgs.nixfmt-tree;

      nixosConfigurations = {
        weatherwax = mkNixosSystem {
          name = "weatherwax";
          extraHomeModules = [ (import ./secrets/weatherwax.nix) ];
        };
        rincewind = mkNixosSystem {
          name = "rincewind";
          extraSystemModules = [ inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x1-yoga ];
        };
        # Build the testing VM with:
        #   nixos-rebuild build-vm --flake .#nixos
        nixos = mkNixosSystem { name = "nixos"; };
      };

      # Atuin is a Fedora-based system (standalone Home Manager)
      homeConfigurations."vojta@atuin" = inputs.home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [
          (import ./hosts/atuin/user.nix)
          (import ./secrets/common.nix)
          (import ./secrets/atuin.nix)
          inputs.nix-flatpak.homeManagerModules.nix-flatpak
          inputs.plasma-manager.homeModules.plasma-manager
        ]
        ++ import ./modules/user;
      };
    };
}
