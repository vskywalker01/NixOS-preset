{config, lib, pkgs, ...}:
{
    config = lib.mkIf (config.applications.gaming.enable) { 
        environment.systemPackages = with pkgs; [
            epic-games-launcher
        ];

    };
}
