{ pkgs, ... }:

{
    services.monado = {
        enable = true;
        defaultRuntime = false;
    };
    
    systemd.user.services.monado.environment = {
        STEAMVR_LH_ENABLE = "1";
        XRT_COMPOSITOR_COMPUTE = "1";
        WMR_HANDTRACKING = "0";
        # XRT_COMPOSITOR_SCALE_PERCENTAGE = "120"; # For anti-aliasing
        # U_PACING_COMP_MIN_TIME_MS = "5"; # uncomment if stuttering
    };
    # Uncomment if it's stuttering
#     systemd.user.services.monado.environment = {};

    # ATTENTION: Add this to the launch line in steamvr titles to use monado instead:
    # PRESSURE_VESSEL_FILESYSTEMS_RW=$XDG_RUNTIME_DIR/monado_comp_ipc %command%
    # You may also need to run systemctl --user start monado.service
    environment.systemPackages = with pkgs; [
        opencomposite
        wayvr
        # these are needed by wlx-overlay-s when a controller is on.. for some reason
        kdePackages.kdialog
        zenity
    ];
    hardware.steam-hardware.enable = true;
    hardware.graphics.enable32Bit = true;

    # bigscreen_beyond.patch will need updated again after switching to kernel 7.3
    # grab from here: https://vronlinux.org/docs/hardware/bigscreen-beyond/
    boot.kernelPatches = [
        {
            name = "beyondfix";
            patch = ./bigscreen_beyond.patch;
        }
        {
            name = "beyondfix-dsc";
            patch = ./bigscreen_beyond_dsc.patch;
        }
        # Supposed to get steam to stop asking for superuser permissions when starting steamvr.
        # It doesn't.
        {
            name = "amdgpu-ignore-ctx-privileges";
            patch = pkgs.fetchpatch {
                name = "cap_sys_nice_begone.patch";
                url = "https://github.com/Frogging-Family/community-patches/raw/master/linux61-tkg/cap_sys_nice_begone.mypatch";
                hash = "sha256-Y3a0+x2xvHsfLax/uwycdJf3xLxvVfkfDVqjkxNaYEo=";
            };
        }
    ];

    # Udev rules for bigscreen beyond
    services.udev.extraRules = ''
    # Bigscreen Beyond
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0101", MODE="0660", GROUP="wheel"
    # Bigscreen Bigeye
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0202", MODE="0660", GROUP="wheel"
    # Bigscreen Beyond Audio Strap
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0105", MODE="0660", GROUP="wheel"
    # Bigscreen Beyond Firmware Mode?
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="4004", MODE="0660", GROUP="wheel"
    '';

    # OpenVR configuration for user matt
#     home-manager.users.matt = {
#         xdg.configFile."openxr/1/active_runtime.json".source = "${pkgs.monado}/share/openxr/1/openxr_monado.json";
#         xdg.configFile."openvr/openvrpaths.vrpath".text = ''
#         {
#             "config" :
#             [
#             "~/.local/share/Steam/config"
#             ],
#             "external_drivers" :
#             [
#                 "/run/media/matt/4578532b-0faa-44cc-b0fb-ce0991329478/home/pop_desktop/steam_library/steamapps/common/Bigscreen Beyond Driver"
#             ],
#             "jsonid" : "vrpathreg",
#             "log" :
#             [
#             "~/.local/share/Steam/logs"
#             ],
#             "runtime" :
#             [
#             "${pkgs.opencomposite}/lib/opencomposite"
#             ],
#             "version" : 1
#         }
#         '';
        ## Make steam the default OpenXR runtime
#         xdg.configFile."openxr/1/active_runtime.json".text = ''
#         {
#             "file_format_version": "1.0.0",
#             "runtime": {
#             "VALVE_runtime_is_steamvr": true,
#             "library_path": "/home/matt/.local/share/Steam/steamapps/common/SteamVR/bin/linux64/vrclient.so",
#             "name": "SteamVR"
#             }
#         }
#         '';
#     };
}
