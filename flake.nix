{
  description = "Homelab NixOS Flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Disko for disk management
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";
    # Minecraft
    nix-minecraft.url = "github:Infinidoge/nix-minecraft";
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, disko, nix-minecraft, ... }@inputs: let
    machines = [
      "hugin"
      "munin"
    ];
  in {
    nixosConfigurations = builtins.listToAttrs (map (name: {
      name = name;
      value = nixpkgs.lib.nixosSystem {
        specialArgs = {
          meta = { hostname = name; };
          inherit inputs nixpkgs-unstable;
        };
        system = "x86_64-linux";
        modules = [
          # Modules
          disko.nixosModules.disko
          nix-minecraft.nixosModules.minecraft-servers
          { nixpkgs.overlays = [ nix-minecraft.overlay ]; }
          ./machines/${name}/hardware-configuration.nix
          ./machines/${name}/configuration.nix
        ] ++ (if builtins.pathExists ./machines/${name}/disko-config.nix
              then [ ./machines/${name}/disko-config.nix ]
              else []);
      };
    }) machines);
  };
}
