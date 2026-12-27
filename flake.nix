{
  description = "Google Antigravity App (Linux, FHS)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      parts = import ./pkgs/antigravity-app.nix { inherit pkgs; };
    in
    {
      packages.${system} = {
        default = parts.wrapped;
        antigravity-app = parts.wrapped;
      };

      nixosModules.default = ./modules/antigravity-app.nix;
      nixosModules.antigravity-app = ./modules/antigravity-app.nix;
    };
}
