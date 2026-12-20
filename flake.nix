{
  description = "NixOS systems and tools by scotte";

  inputs = {
    # Pin our primary nixpkgs repository. This is the main nixpkgs repository
    # we'll use for our configurations. Be very careful changing this because
    # it'll impact your entire system.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    # Used to get ibus 1.5.29 which has some quirks we want to test.
    nixpkgs-old-ibus.url = "github:nixos/nixpkgs/e2dd4e18cc1c7314e24154331bae07df76eb582f";

    # We use the unstable nixpkgs repo for some packages.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    # Master nixpkgs is used for really bleeding edge packages. Warning
    # that this is extremely unstable and shouldn't be relied on. Its
    # mostly for testing.
    nixpkgs-master.url = "github:nixos/nixpkgs";

    # snapd
    nix-snapd.url = "github:nix-community/nix-snapd";
    nix-snapd.inputs.nixpkgs.follows = "nixpkgs";

    # No release-26.11 branch exists yet; master tracks 26.11. Switch to
    # release-26.11 once it's cut.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # I think technically you're not supposed to override the nixpkgs
    # used by neovim but recently I had failures if I didn't pin to my
    # own. We can always try to remove that anytime.
    neovim-nightly-overlay = {
      url = "github:nix-community/neovim-nightly-overlay";
    };

    # Other packages
    jujutsu.url = "github:martinvonz/jj";
    zig.url = "github:mitchellh/zig-overlay";
    bacon-ls.url = "github:crisidev/bacon-ls";
  };

  outputs = { self, nixpkgs, home-manager, ... }@inputs: let
    # Overlays is the list of overlays we want to apply from flake inputs.
    overlays = [
      inputs.zig.overlays.default

      (final: prev: rec {
        # gh CLI on stable has bugs.
        gh = inputs.nixpkgs-unstable.legacyPackages.${prev.stdenv.hostPlatform.system}.gh;

        # jj's overlay builds against the ambient (stable) rustc, but jj-cli
        # now requires a newer rustc than nixpkgs stable ships. Use jj's own
        # `packages.default`, which pins a sufficient rustc via rust-overlay.
        jujutsu = inputs.jujutsu.packages.${prev.stdenv.hostPlatform.system}.default;

        # Want the latest version of these
        claude-code = inputs.nixpkgs-unstable.legacyPackages.${prev.stdenv.hostPlatform.system}.claude-code;
        # nushell = inputs.nixpkgs-unstable.legacyPackages.${prev.stdenv.hostPlatform.system}.nushell;

        # Neovim nightly renamed nvim.desktop to org.neovim.nvim.desktop, but the
        # wrapper in nixos-26.11 still expects the old name. Use unstable's
        # wrapper. Remove once 26.11 ships a Neovim with the new name.
        wrapNeovimUnstable = final.callPackage
          "${inputs.nixpkgs-unstable}/pkgs/applications/editors/neovim/wrapper.nix" { };

        ibus = ibus_stable;
        ibus_stable = inputs.nixpkgs.legacyPackages.${prev.stdenv.hostPlatform.system}.ibus;
        ibus_1_5_29 = inputs.nixpkgs-old-ibus.legacyPackages.${prev.stdenv.hostPlatform.system}.ibus;
        ibus_1_5_31 = inputs.nixpkgs-unstable.legacyPackages.${prev.stdenv.hostPlatform.system}.ibus;
      })
    ];

    mkSystem = import ./lib/mksystem.nix {
      inherit overlays nixpkgs inputs;
    };
  in {
    nixosConfigurations.vm-aarch64 = mkSystem "vm-aarch64" {
      system = "aarch64-linux";
      user   = "scotte";
    };
  };
}
