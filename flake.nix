{
  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    haskell-flake.url = "github:srid/haskell-flake";

  };

  outputs =
    inputs@{ self
    , flake-parts
    , haskell-flake
    , nixpkgs
    , ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      imports = [
        haskell-flake.flakeModule
      ];

      perSystem =
        { pkgs, system, config, ... }: {
          haskellProjects.default = {
            basePackages = pkgs.haskell.packages.ghc912;

            devShell = {
              enable = true;
              tools = hp: {
                # treefmt = config.treefmt.build.wrapper;
                hpack = hp.hpack;
              };
              hlsCheck.enable = false;
            };

            autoWire = [ "packages" "apps" "checks" ];

            settings = {
              parser = {
                check = false;
              };
            };
          };

          devShells.default = pkgs.mkShell {
            # inherit LD_LIBRARY_PATH buildInputs nativeBuildInputs;
            # packages = devPackages;
            inputsFrom = [
              config.haskellProjects.default.outputs.devShell
            ];
          };
        };
    };
}
