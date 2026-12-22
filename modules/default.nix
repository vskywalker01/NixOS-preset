{config, lib, pkgs, inputs, ...}:
{
    options.applications.gaming.enable = lib.mkOption {
        type = lib.types.bool; 
        default = false;
        description = "Enable gaming application stock";
    };
    options.applications.cads.enable = lib.mkOption {
        type = lib.types.bool; 
        default = false;
        description = "Enable cads application stock";
    };
    options.applications.video-editing.enable = lib.mkOption {
        type = lib.types.bool; 
        default = false;
        description = "Enable video-editing application stock";
    };
    options.applications.tools.enable = lib.mkOption {
        type = lib.types.bool; 
        default = false;
        description = "Enable tools application stock";
    };
    options.applications.office.enable = lib.mkOption {
        type = lib.types.bool; 
        default = false;
        description = "Enable office application stock";
    };
    options.applications.developing.enable = lib.mkOption {
        type = lib.types.bool; 
        default = false;
        description = "Enable developing application stock";
    };
    options.applications.ai.enable = lib.mkOption {
        type = lib.types.bool; 
        default = false;
        description = "Enable ai application stock";
    };
    options.applications.vnc.enable = lib.mkOption {
        type = lib.types.bool; 
        default = false; 
        description = "enable VNC server for desktop environments";
    };


    imports = [
        ./hardware
        ./home
        ./system
    ];
    config = {
        environment.systemPackages = [
            inputs.nix-alien.packages.${pkgs.system}.nix-alien
        ];
        programs.nix-ld.enable = true;
    };
}
