{
  description = "Claude Code for Nix, tracking the latest upstream release";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      # Claude Code is unfree. Allow exactly that one package so the flake's
      # own outputs build without the consumer setting allowUnfree.
      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
          config.allowUnfreePredicate = pkg: lib.getName pkg == "claude-code";
        };

      forAllSystems = f: lib.genAttrs systems (system: f (pkgsFor system));
    in
    {
      overlays.default = final: _prev: {
        claude-code = final.callPackage ./package.nix { };
      };

      packages = forAllSystems (pkgs: {
        default = pkgs.claude-code;
        inherit (pkgs) claude-code;
      });

      # The package runs `claude --version` as its install check, so building
      # it is the test.
      checks = forAllSystems (pkgs: {
        inherit (pkgs) claude-code;
      });
    };
}
