## This file's job is to jiggle the mouse when the laptop returns from sleep.
# The screen doesn't wake on its own for some reason.
{ config, pkgs, lib, ... }:

let
  mouseJiggleScript = pkgs.writeShellScript "mouse-jiggle" ''
    # Wait for display to be ready after resume
    ${pkgs.coreutils}/bin/sleep 1

    # Wait for ydotoold socket to be available (up to 5 seconds)
    for i in $(${pkgs.coreutils}/bin/seq 1 50); do
      if [ -S /run/ydotoold/socket ]; then
        break
      fi
      ${pkgs.coreutils}/bin/sleep 0.1
    done

    # Jiggle: small move right, then back
    export YDOTOOL_SOCKET=/run/ydotoold/socket
    ${pkgs.ydotool}/bin/ydotool mousemove -- 10 0 || true
    ${pkgs.coreutils}/bin/sleep 0.1
    ${pkgs.ydotool}/bin/ydotool mousemove -- -10 0 || true
  '';
in
{
  # Enable the ydotool system daemon
  programs.ydotool.enable = true;

  # Make ydotool available system-wide
  environment.systemPackages = with pkgs; [ ydotool ];

  # Run the jiggle after resume
  systemd.services.mouse-jiggle-resume = {
    description = "Jiggle mouse on resume to fix KDE Wayland display issues";
    after = [
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
      "ydotoold.service"
    ];
    wants = [ "ydotoold.service" ];
    wantedBy = [
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];

    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${mouseJiggleScript}";
    };
  };
}
