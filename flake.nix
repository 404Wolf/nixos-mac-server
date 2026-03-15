{
  description = "Collection of Wolf's NixOS and Home Manager Config";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    treefmt-nix.url = "github:numtide/treefmt-nix";

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    sops-nix.url = "github:Mic92/sops-nix";
    flake-utils.url = "github:numtide/flake-utils";

    nix-colors.url = "github:misterio77/nix-colors";

    nix-neovim.url = "github:404Wolf/nix-neovim";
    sound-effects-cli = {
      url = "github:404Wolf/sound-effects-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    cartographcf.url = "github:404Wolf/CartographCF";

    zed-extensions = {
      url = "github:DuskSystems/nix-zed-extensions";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      home-manager,
      ...
    }@inputs:
    let
      system = "x86_64-linux";

      pkgs-options = {
        inherit system;
        config = {
          allowUnfree = true;
        };
      };

      primary-user = "wolf";

      pkgs = import nixpkgs (
        pkgs-options
        // {
          overlays = (
            [
              (final: prev: {
                wrappedNvim = inputs.nix-neovim.packages.${system}.default;
                cartographcf = inputs.cartographcf.packages.${system}.default;
                sound-effects-cli = inputs.sound-effects-cli.packages.${system}.default;
              })
              inputs.zed-extensions.overlays.default
            ]
            ++ (import ./overlays.nix)
          );
        }
      );

      helpers = pkgs.callPackage ./utils.nix { };

      baseModules = [
        home-manager.nixosModules.home-manager
        {
          home-manager = {
            users.wolf = ./home/users/${primary-user};
            sharedModules = [
              inputs.zed-extensions.homeManagerModules.default
            ];
          };
        }
        inputs.sops-nix.nixosModules.sops
        ./nixos
        ./sops.nix
      ];
    in
    {
      nixosConfigurations.default = nixpkgs.lib.nixosSystem rec {
        inherit system pkgs;
        specialArgs = {
          inherit
            inputs
            system
            helpers
            primary-user
            ;
          nix-colors = inputs.nix-colors;
        };
        modules = baseModules ++ [
          {
            home-manager.extraSpecialArgs = {
              inherit
                pkgs
                system
                inputs
                helpers
                primary-user
                ;
              nix-colors = inputs.nix-colors;
            };
            home-manager.backupFileExtension = "bak";
          }
        ];
      };
    }
    // flake-utils.lib.eachDefaultSystem (system: {
      devShells.default = pkgs.mkShell {
        packages = with pkgs; [
          pkgs.wrappedNvim
          nil
          git
          nix
          sops
          gitleaks
          alejandra
          nixfmt
        ];
      };

      formatter =
        let
          treefmtconfig = inputs.treefmt-nix.lib.evalModule pkgs {
            projectRootFile = "flake.nix";
            programs.alejandra.enable = true;
            programs.shellcheck.enable = true;
            settings.formatter.shellcheck.excludes = [ ".envrc" ];
          };
        in
        treefmtconfig.config.build.wrapper;

      apps = {
        rebuild = flake-utils.lib.mkApp {
          drv = pkgs.writeShellApplication {
            name = "rebuild";
            text = builtins.readFile ./rebuild.sh;
            runtimeInputs = with pkgs; [
              git
              nix
              nix-output-monitor
            ];
          };
        };
        vm = flake-utils.lib.mkApp {
          drv = pkgs.writeShellScriptBin "vm" ''
            ${self.nixosConfigurations.default.config.system.build.vm}/bin/run-*
          '';
        };
      };

      packages.default =
        let
          targetSystem = "aarch64-linux";
          # Build crossPkgs at import time (localSystem/crossSystem), not via module
          # options. This avoids the infinite recursion that occurs when
          # nixpkgs.hostPlatform/buildPlatform are set as module options: home-manager
          # needs pkgs → useGlobalPkgs reads config.nixpkgs.pkgs → evaluating that
          # requires evaluating all modules → home-manager needs pkgs → loop.
          # Passing pkgs directly to nixosSystem breaks the cycle.
          crossPkgs = import nixpkgs {
            localSystem = system; # x86_64-linux from eachDefaultSystem
            crossSystem = targetSystem;
            config.allowUnfree = true;
            overlays = [
              (final: prev: {
                wrappedNvim = inputs.nix-neovim.packages.${targetSystem}.default;
                cartographcf = inputs.cartographcf.packages.${targetSystem}.default;
                sound-effects-cli = inputs.sound-effects-cli.packages.${targetSystem}.default;
              })
              inputs.zed-extensions.overlays.default
            ] ++ (import ./overlays.nix);
          };
        in
        (nixpkgs.lib.nixosSystem {
          pkgs = crossPkgs; # system inferred as aarch64-linux from pkgs.stdenv.hostPlatform
          specialArgs = {
            inherit inputs helpers primary-user;
            system = targetSystem;
            nix-colors = inputs.nix-colors;
          };
          modules = baseModules ++ [
            (nixpkgs + "/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix")
            {
              home-manager.extraSpecialArgs = {
                pkgs = crossPkgs; # explicitly provided → no _module.args recursion
                inherit inputs helpers primary-user;
                system = targetSystem;
                nix-colors = inputs.nix-colors;
              };
              home-manager.backupFileExtension = "bak";
            }
          ];
        }).config.system.build.isoImage;
    });
}
