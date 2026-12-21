{config, lib, pkgs, ...}:    
{
    config = lib.mkIf (config.services.caddy.enable) {
        environment.systemPackages = with pkgs; [
            wakeonlan 
            wol 
        ];
        systemd.services.caddy.path = with pkgs; [
            nss.tools
        ];
        services.caddy = {
            package = pkgs.caddy.withPlugins {
                plugins = [
                    "github.com/dulli/caddy-wol@v1.0.0"
                ];
                hash = "sha256-CWTTVRrusTmdFjHN5gSTNyrO4oQb3L2TfWtyunjYURY=";
            };
            globalConfig = ''
                order wake_on_lan before respond
                local_certs
            '';
        };
        networking.firewall.allowedTCPPorts = [ 80 443 53 9000];
        networking.firewall.allowedUDPPorts = [53];
    };
}
