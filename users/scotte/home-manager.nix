{ inputs, ... }:

{ config, lib, pkgs, ... }:

let
  sources = import ../../nix/sources.nix;

  # For our MANPAGER env var
  # https://github.com/sharkdp/bat/issues/1145
  manpager = (pkgs.writeShellScriptBin "manpager" ''
    cat "$1" | col -bx | bat --language man --style plain
  '');
in {
  # Home-manager 22.11 requires this be set. We never set it so we have
  # to use the old state version.
  home.stateVersion = "24.11";

  # Disabled for now since we mismatch our versions. See flake.nix for details.
  home.enableNixpkgsReleaseCheck = false;

  # We manage our own Nushell config via Chezmoi
  home.shell.enableNushellIntegration = false;

  xdg.enable = true;

  #---------------------------------------------------------------------
  # Packages
  #---------------------------------------------------------------------

  # Packages I always want installed. Most packages I install using
  # per-project flakes sourced with direnv and nix-shell, so this is
  # not a huge list.
  home.packages = [
    pkgs._1password-cli
    pkgs.argc
    pkgs.atuin
    pkgs.bat
    pkgs.bacon
    inputs.bacon-ls.defaultPackage.${pkgs.stdenv.hostPlatform.system}
    pkgs.chezmoi
    pkgs.clang
    pkgs.claude-code
    pkgs.delta
    pkgs.eza
    pkgs.fd
    pkgs.firefox
    pkgs.fzf
    pkgs.gh
    pkgs.ghostty
    pkgs.git
    pkgs.go
    pkgs.gopls
    pkgs.gum
    pkgs.htop
    pkgs.jq
    pkgs.nettools
    pkgs.bash-language-server
    pkgs.ripgrep
    pkgs.rofi
    pkgs.rust-analyzer
    pkgs.sesh
    pkgs.sops
    pkgs.starship
    pkgs.tmux
    pkgs.tree
    pkgs.watch
    pkgs.vscode-langservers-extracted
    pkgs.yaml-language-server
    pkgs.zoxide
  ];

  #---------------------------------------------------------------------
  # Env vars and dotfiles
  #---------------------------------------------------------------------

  home.sessionVariables = {
    LANG = "en_US.UTF-8";
    LC_CTYPE = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
    EDITOR = "nvim";
    PAGER = "less -FirSwX";
    MANPAGER = "${manpager}/bin/manpager";
  };

  xdg.configFile = {
    "rofi/config.rasi".text = builtins.readFile ./rofi;
    "fish/functions/fisher.fish".source = pkgs.fetchurl {
      url = "https://git.io/fisher";
      sha256 = "sha256-D7bIGuMAPpW1Zxdm+mwlw1lwZuKZZbd3L2wbAHOHNW0="; # Replace with actual hash
    };
  };

  #---------------------------------------------------------------------
  # Programs
  #---------------------------------------------------------------------

  programs.gpg.enable = true;

  programs.direnv= {
    enable = true;
  };

  programs.jujutsu = {
    enable = true;
    # Defaults to on when Emacs is enabled, which makes HM write
    # ~/.config/jj/config.toml. We manage that file by hand.
    ediff = false;
  };

  programs.neovim = {
    enable = true;
    package = inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default;

    # init.lua is managed by hand (lazy.nvim). Load HM's generated config via
    # the wrapper instead of writing ~/.config/nvim/init.lua.
    sideloadInitLua = true;

    # Keep the pre-26.05 provider defaults.
    withRuby = true;
    withPython3 = true;
  };

  programs.emacs = {
    enable = true;
    # Pure GTK build: native Wayland, so it scales properly on HiDPI.
    package = pkgs.emacs-pgtk;
    # Elisp packages are managed by our own config; only the compiled
    # tree-sitter grammars come from Nix.
    extraPackages = epkgs: [ epkgs.treesit-grammars.with-all-grammars ];
  };

  services.gpg-agent = {
    enable = true;
    pinentry.package = pkgs.pinentry-tty;

    # cache the keys forever so we don't get asked for a password
    defaultCacheTtl = 31536000;
    maxCacheTtl = 31536000;
  };

  xresources.extraConfig = builtins.readFile ./Xresources;

  # Make cursor not tiny on HiDPI screens
  home.pointerCursor = lib.mkIf true {
    enable = true;
    name = "Vanilla-DMZ";
    package = pkgs.vanilla-dmz;
    size = 128;
    x11.enable = true;
  };
}
