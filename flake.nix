{
  description = "Flake for embedded rust projects.";

  inputs = {

    nixpkgs.url = "nixpkgs/nixpkgs-unstable";

    flake-parts.url = "github:hercules-ci/flake-parts";

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    }; 

    nil.url = "github:oxalica/nil";

  };

  outputs = { flake-parts, rust-overlay, nil, ... } @ inputs: flake-parts.lib.mkFlake { inherit inputs; } {

    perSystem = { config, self', inputs', pkgs, system, ... }: {

      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        overlays = [ rust-overlay.overlays.default ];
      };

      devShells.default = pkgs.mkShell (
        let 
          avrBuildPkgs = pkgs.pkgsCross.avr.buildPackages;
        in {

        buildInputs = with pkgs; [

          # Language servers (optional):
          nil.packages.${system}.default
          rust-analyzer

          # Packages used by AVR-microcontrollers:
          avrBuildPkgs.gcc
          (
            rust-bin.selectLatestNightlyWith (
              toolchain: toolchain.minimal.override {
                extensions = [ "rust-src" "llvm-tools" ];
                # No targets necessary.
              }
            )
          )
          cargo-binutils
          cargo-generate
          avrdude
          (if pkgs.hostPlatfrom.isDarwin 
            then ravedude.overrideAttrs (prev: {
              meta.platforms = pkgs.lib.platforms.all;
              buildInputs = [];  # This would normally include udev which is unavailable on platforms darwin.
            })
            else ravedude 
          )

        ];

        shellHook = ''
          echo "For projects using AVR-microcontrollers run ..."
          echo "$ cargo generate --git https://github.com/Rahix/avr-hal-template.git"
          echo "... and remove the newly created rust-toolchain.toml file."
        '';

      });

    };

  systems = [
    "x86_64-linux"
    "aarch64-linux"
    "x86_64-darwin"
    "aarch64-darwin"
  ];

  };
}