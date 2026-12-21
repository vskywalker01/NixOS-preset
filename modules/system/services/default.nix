{config, lib, pkgs, ...}:
{
    imports = [
        ./llama-cpp
        ./open-webui
        ./printers
        ./samba
        ./sshd
        ./vpn
        ./firewall
        ./tailscale
        ./octoprint
        ./filebrowser
        ./minecraft
        ./caddy
        ./hdparm
    ];
}
