{ config, pkgs, lib, ... }: {
  imports = [
    ./hardware/vm-aarch64.nix
    ./vm-shared.nix
  ];

  # Setup qemu so we can run x86_64 binaries
  boot.binfmt.emulatedSystems = ["x86_64-linux"];

  # Interface is this on M1
  networking.interfaces.enp10s0.useDHCP = true;

  # Lots of stuff that uses aarch64 that claims doesn't work, but actually works.
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.allowUnsupportedSystem = true;

  # This works through our custom module imported above
  virtualisation.vmware.guest.enable = true;

  # Both the vmblock-fuse mount (from the vmware guest module) and the /host
  # vmhgfs-fuse mount below need FUSE. nixos-26.11 no longer enables this by
  # default.
  programs.fuse.enable = true;

  # nixos-26.11 removed fuse2, so nothing provides the `mount.fuse` helper
  # that mount(8) needs for `fuse`/`fuse.*` filesystem types. Without it,
  # mount passes options straight to the kernel and both mounts fail
  # ("Unknown parameter 'umask'"). fuse3's helper handles these types.
  environment.systemPackages = [
    (pkgs.runCommand "mount-fuse-compat" { } ''
      mkdir -p $out/bin
      test -x ${lib.getBin pkgs.fuse3}/bin/mount.fuse3
      ln -s ${lib.getBin pkgs.fuse3}/bin/mount.fuse3 $out/bin/mount.fuse
    '')
  ];

  # Share our host filesystem
  fileSystems."/host" = {
    fsType = "fuse./run/current-system/sw/bin/vmhgfs-fuse";
    device = ".host:/";
    options = [
      "umask=22"
      "uid=1000"
      "gid=1000"
      "allow_other"
      "auto_unmount"
      "defaults"
      # Don't drop into emergency mode if the share is unavailable.
      "nofail"
    ];
  };
}
