{ config, pkgs, lib, inputs, ... }: 
let
    #Unstable channel 
    unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};

    #Automatic script for ryzenadj
    ryzenadjDynamic = pkgs.writeShellScript "ryzenadj-dynamic" ''
        AC_STATUS=$(cat /sys/class/power_supply/AC*/online)

        if [ "$AC_STATUS" = "1" ]; then
          exec ${pkgs.ryzenadj}/bin/ryzenadj -f 85
        else
          exec ${pkgs.ryzenadj}/bin/ryzenadj -f 60
        fi
      '';
    
    #batteryDynamic = pkgs.writeScriptBin "charge-upto" ''
        #!${pkgs.bash}/bin/bash
    #    echo ''${1:-100} > /sys/class/power_supply/BAT?/charge_control_end_threshold
    #'';
    
    #batteryChargeLimit = 80;

in {
    options.hardware.asus.FA507NU.enable = lib.mkOption {
        type = lib.types.bool; 
        default = false;
        description = "Enable hardware profile for ASUS TUF A15 (FA507NU)";
    };
    imports = [
        ./asusd
        inputs.cardwire.nixosModules.default
    ];
    
    config = lib.mkIf (config.hardware.asus.FA507NU.enable) {
        # ----- Addition packages ------
        environment.systemPackages = [
            pkgs.ryzenadj
            pkgs.supergfxctl
            #batteryDynamic
            pkgs.lsof 
            pkgs.pciutils
        ];

        # ----- Boot/system settings -----

        #USe latest kernel and enable proprietary drivers
        boot = {
            loader = { 
                systemd-boot.enable = false;
                efi.canTouchEfiVariables = true;
            };
            lanzaboote.enable = true;
            kernelPackages = pkgs.linuxPackages_latest;
            kernelParams = ["mem_sleep_default=s2idle" "amd_pstate=active" "usbcore.autosuspend=1" "lsm=landlock,lockdown,yama,integrity,apparmor,bpf"];
            extraModprobeConfig = ''
                options nvidia NVreg_EnableS0ixPowerManagement=1
            '';
        };

        powerManagement.enable = true;

        hardware.enableAllFirmware = false;
        hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
        services.fstrim.enable = lib.mkDefault true;        
        services.irqbalance.enable = true;
        # Battery charge limit 
        #systemd.services.battery-charge-threshold = {
        #    wantedBy = [
        #        "local-fs.target"
        #        "suspend.target"
        #        "suspend-then-hibernate.target"
        #        "hibernate.target"
        #    ];
        #    after = [
        #        "local-fs.target"
        #        "suspend.target"
        #        "suspend-then-hibernate.target"
        #        "hibernate.target"
        #    ];
        #    description = "Set the battery charge threshold to ${toString batteryChargeLimit}%";
        #    startLimitBurst = 5;
        #    startLimitIntervalSec = 1;
        #    serviceConfig = {
        #        Type = "oneshot";
        #        Restart = "on-failure";
        #        ExecStart = "${pkgs.runtimeShell} -c 'echo ${toString batteryChargeLimit} > /sys/class/power_supply/BAT?/charge_control_end_threshold'";
        #    };
        #};


        # ----- Memory options -----
        #enable zram and 16GB swap
        zramSwap.enable = true; 
        swapDevices = [{
            device = "/swapfile";
            size = 16 * 1024; # 16GB
        }];

        # ----- Nvidia drivers -----
        #Sets the correct PCI ID for the AMD GPU
        services.supergfxd.enable = false;
        
        services.cardwire = {
            enable = true;
            package = unstable.cardwire;
            settings = {
                auto_apply_gpu_state = true;
                experimental_nvidia_block = true;
                battery_auto_switch = true;
                battery_auto_switch_mode = "hybrid";
                external_display_auto_switch = true;
            };
        };
        #Using nvidia drivers + optimus 
        services.xserver.videoDrivers = [ "nvidia" ];
        boot.kernelModules = [ "nvidia" "nvidia_modeset" "nvidia_uvm" "nvidia_drm" ];
        boot.extraModulePackages = [ config.boot.kernelPackages.nvidia_x11 ];
        hardware.nvidia = {
            #branch = "latest";
            package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
                version = "620.73.04";
                sha256_64bit = "sha256-tfLi1dqENbMlOTBAFbib9+si/grsjNaQW3puip+bjxs=";
                sha256_aarch64 = "sha256-45qzfs3hs9hn4tkrrfmripadvpzqqksb7paezas+xka=";
                openSha256 = "sha256-+GPU2bXC/QWZTt0eH3dTvI0bMAta1GCdU2WFI4E4LWE=";
                settingsSha256 = "sha256-Wrv0F7Eo9X/0Xv5DclI9aIe3FcRtbu9okQJuWBjL8es=";
                persistencedSha256 = "sha256-QOndl1q7veD5aB6AfEe0/K2QHR8+ftLsei/aQrUCN3Q=";   
                patchesOpen = [
                    (pkgs.fetchpatch {
                        url = "https://github.com/NVIDIA/open-gpu-kernel-modules/commit/c66b7b8abd779011b34ea6285487f0d1f5aa1f5a.patch";
                        hash = "sha256-rjexy5jKuzG3EUPcWEtYJJxWx3iiAg8R3H602Fu0tlo=";
                    })
                ];
            };

            powerManagement = {
                enable = lib.mkDefault true;
                finegrained = true; 
            };
            modesetting.enable = lib.mkDefault true;
            nvidiaSettings = lib.mkDefault true;

            #config.boot.kernelPackages.nvidiaPackages.latest;
            open = true; 
            prime = {
                offload.enable = true;
                amdgpuBusId = lib.mkForce "PCI:35@0:00:0";
                nvidiaBusId = "PCI:1@0:0:0";
            };
        };
        hardware.nvidia-container-toolkit = lib.mkIf (config.virtualisation.docker.enable) {
            enable = lib.mkDefault false;
        };
        virtualisation.docker.rootless.daemon.settings.features = lib.mkIf (config.virtualisation.docker.enable) {
            cdi= lib.mkForce true;
        };
        
        # ----- Thermal control ------
        # Set limit temperature to avoid CPU overheating using ryzenadj
        services.asusd.enable = true;
        services.power-profiles-daemon.enable = lib.mkForce false;
        systemd.services.ryzenadj = {
          description = "RyzenAdj";
          after = [ "sysinit.target" ]; 
          wantedBy = [ "multi-user.target" ]; 
          serviceConfig = {
            Restart = "always"; 
            RestartSec = "10";
            ExecStart = ryzenadjDynamic;  
            User = "root";
          };
        };
        networking.networkmanager.wifi.powersave = true;
        services.tailscale = {
            enable = true;
        };

    };
}
