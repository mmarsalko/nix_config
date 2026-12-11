{ config, pkgs, inputs, lib, ... }:

let
      unstable = import <nixos-unstable> {};
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      inputs.home-manager.nixosModules.default
      ../../modules/nixos/main-user.nix
      ../../modules/nixos/general.nix
      ../../modules/nixos/flatpak.nix
      ../../modules/nixos/wayland.nix
      ../../modules/nixos/gamedev.nix
      ./mouse-jiggle.nix

      ./kill-bluetooth-on-sleep.nix
#       ./modules/nixos/network-mounts-tailscale.nix

      ## Add unstable modules:
      <nixos-unstable/nixos/modules/services/networking/tailscale.nix>
      <nixos-hardware/framework/16-inch/7040-amd>
    ];

    # Flakeys
    nix.settings.experimental-features = [ "nix-command" "flakes" ];

    users.users.matt = {
        isNormalUser = true;
        description = "matt-lappy";
        extraGroups = [ "networkmanager" "wheel" "podman" "adbusers" "dialout" ];
        shell = pkgs.bash;
        packages = with pkgs; [
            bat
            ktailctl  # Tailscale GUI
            acpica-tools
            android-tools
        ];
    };

    environment.systemPackages = with pkgs; [
        framework-tool
    ];
    programs.htop.enable = true;

    # Bootloader.
    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;
    boot.kernelPackages = pkgs.linuxPackages_latest;

    # 4/3/26 This disables PSR-SU (display power saving feature) to resolve artifacting issues
    # Try turning it back on sometime later, maybe the issue eventually gets fixed.
    boot.kernelParams = [
      "amdgpu.dcdebugmask=0x410"
      "quiet" "splash" "rd.systemd.show_status=false" "rd.udev.log_level=3"
      "udev.log_level=3" "log_level=3" "udev.log_priority=3" "boot.shell_on_fail"  # Boot STFU params
    ];

    boot.plymouth = {
      enable = true;
      theme = "bgrt"; # UEFI's logo
    };

    services.bootvine.enable = true; # Cool powerup/shutdown sequence
    services.bootvine.kmscon.enable = true; # Looks nicer?
    # Todo: set to a nice font.
    #services.kmscon.config.font-name = "JetBrainsMono Nerd Font Mono";

#     services.displayManager.sddm.enable = true;
    services.displayManager.plasma-login-manager.enable = true;
    # Quieter boot
    boot.initrd.verbose = false;
    boot.consoleLogLevel = 0;

    # Don't show generation select for too long
    boot.loader.timeout = 1;

    boot.supportedFilesystems = [ "ntfs" ];

    # Laptop power management
    # It's claimed that ppd works better on AMD laptops, but my system has much better battery life
    # using tlp. Swap these if you experiencce otherwise.
    services.power-profiles-daemon.enable = false;
    services.tlp.enable = true;
    powerManagement.enable = true;  # Enables hibernate?
    powerManagement.cpuFreqGovernor = "powersave";

    networking.hostName = "nixos_lappy"; # Define your hostname.

    # Might resolve DNS issues on resume from suspend?
    networking.useNetworkd = true;
    systemd.network.enable = true;
    systemd.network.wait-online.enable = false;

    # Tell the system to boot from the swap device on resume from hibernation
    boot.resumeDevice = "/dev/nvme0n1p2";
    boot.initrd.systemd.enable = true;

    # Disable hibernation memory check (systemd bug workaround)
    systemd.services.systemd-logind.environment = {
      SYSTEMD_BYPASS_HIBERNATION_MEMORY_CHECK = "1";
    };

    # For some reason, suspend-then-hibernate doesn't work without
    # Explicitly setting HibernateDelaySec myself.
    # No longer needed/supported 3/30/26
#     systemd.sleep.extraConfig = ''
#         HibernateDelaySec=120m
#         SuspendState=mem
#     '';
    systemd.sleep.settings.Sleep = {
        HibernateDelaySec = "1h";
        SuspendState="mem";
    };
    # ──────────────────────────────────────────
    # Hibernate / Suspend-to-RAM configuration
    # ──────────────────────────────────────────

    # Set a sensible hibernate image size (8 GB)
    # - This shrinks the image from ~12-13 GB to ~8 GB
    # - Reduces resume time significantly
    # - Avoids the aggressive "set to 0" approach that drops all cache
    systemd.services.setHibernateImageSize = {
      description = "Set hibernate image size for faster resume";
      wantedBy = [ "multi-user.target" ];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${pkgs.bash}/bin/bash -c 'echo 8589934592 > /sys/power/image_size'";
      };
    };

    # ──────────────────────────────────────────


    # platform and cpu options
    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
    hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

    # Shortcuts/Aliases
    programs.fish.shellAliases= {
      cat = "bat --paging=never";
      rebuild = "sudo nixos-rebuild switch --impure --flake /etc/nixos/#nixos_laptop";
      upgrade = "sudo nix flake update --flake ~/nixos/flake.nix && sudo nixos-rebuild switch --impure --upgrade --flake /etc/nixos/#nixos_laptop";
    };
    # Set up tailscale (disable stable modules)
    disabledModules = [ "services/networking/tailscale.nix" ];
    services.tailscale.enable = true;
    services.tailscale.useRoutingFeatures = "client";
    services.tailscale.package = unstable.tailscale;

    # Fingerprint sensor is too buggy in KDE. Remove it.
    services.fprintd.enable = false;
    system.stateVersion = "23.11"; # Did you read the comment?
}
