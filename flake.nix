{
  description = "NixOS configuration for think-p300";

  inputs = {
    # Run `nix flake update` to move both inputs to the latest revisions of
    # their branches, and commit the resulting flake.lock.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      ...
    }:
    {
      nixosConfigurations.think-p300 = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit nixpkgs-unstable; };
        modules = [
          ./configuration.nix
          {
            # Record the commit of this repository in the system, as shown by
            # `nixos-version --configuration-revision`.
            system.configurationRevision = self.rev or self.dirtyRev or null;
          }
        ];
      };

      # `nix fmt` formats every .nix file in the repository.
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;
    };
}
