{
  description = "Lua and Fennel front end for d-SEAMS: LAMMPS, XYZ, optional .con (readcon-core) and PDB/GRO/DCD (chemfiles) reads; neighbour lists, rings, cages, CHILL and CHILL+, Steinhardt Ql, RDF, coordination numbers, density, hydrogen bonds, topology fingerprints, and site domains";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgsIntelDarwin.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    # Source only: meson builds seams-core as a static subproject.
    seams-core = {
      # [[[cog
      # import dseams_version as v
      # cog.outl(f'      url = "github:d-SEAMS/seams-core/v{v.VERSION}";')
      # ]]]
      url = "github:d-SEAMS/seams-core/8e52906d01d3395b87fe2b1f563521b771dabb9e";
      # [[[end]]]
      flake = false;
    };
  };

  outputs =
    { self, nixpkgs, nixpkgsIntelDarwin, seams-core }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = lib.genAttrs systems;
      pkgsFor =
        system:
        if system == "x86_64-darwin" then
          nixpkgsIntelDarwin.legacyPackages.${system}
        else
          nixpkgs.legacyPackages.${system};
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          # Rust 1.95 and LLVM 21 agree on the x86 VNNI intrinsic in rgsafemath.
          rustTools =
            if system == "x86_64-linux" then
              nixpkgsIntelDarwin.legacyPackages.${system}.rustPackages_1_95
            else
              pkgs;
          dseams = pkgs.callPackage ./nix/package.nix {
            inherit (rustTools) cargo rustc;
            seams-core-src = seams-core;
          };
        in
        {
          inherit dseams;
          default = dseams;
        }
      );

      checks = forAllSystems (system: {
        dseams = self.packages.${system}.default;
        default = self.checks.${system}.dseams;
      });

      devShells = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          dseams = self.packages.${system}.default;
        in
        {
          default = pkgs.mkShell {
            name = "dseams-dev";
            inputsFrom = [ dseams ];
            packages = with pkgs; [
              lua5_4
              gdb
            ];
            env = {
              LUA_PATH = "${dseams}/share/luadseams/lua/?.lua;;";
              LUA_CPATH = "${dseams}/lib/?.so;;";
            };
          };
        }
      );

      formatter = forAllSystems (system: (pkgsFor system).nixfmt);
    };
}
