{config, lib, pkgs, ...}:
{
    config = lib.mkIf (config.applications.gaming.enable) { 
        #enabling steam 
        programs.steam = {
            enable = true;
            remotePlay.openFirewall = lib.mkDefault true;
            dedicatedServer.openFirewall = lib.mkDefault true; 
            localNetworkGameTransfers.openFirewall = lib.mkDefault true; 
            gamescopeSession.enable = lib.mkDefault true;
            
            #adding proton-ge 
            extraCompatPackages = with pkgs; [
                proton-ge-bin
            ];   
        };
    };
}
