{config, pkgs, lib, inputs, ...}:
{
    options.services.open-webui.backend = {
        enable = lib.mkOption {
            type = lib.types.bool; 
            default = false;
            description = "Enable open-webui backend connection";
        };
        server = lib.mkOption {
            type = lib.types.str; 
            default = "127.0.0.1";
            description = "ip address of the server";
        };
        port = lib.mkOption {
            type = lib.types.int; 
            default = config.services.open-webui.port;
            description = "port of the server";
        };
    };

    imports = [
        ./proxy.nix
    ];
    config = lib.mkIf (config.services.open-webui.enable) {
        services.open-webui = {
            host = "0.0.0.0";
            environment = {
                ENABLE_OLLAMA_API="false";

                OPENAI_API_BASE_URL= lib.mkIf (config.services.open-webui.backend.enable) "http://${toString config.services.open-webui.backend.server}:${toString config.services.open-webui.backend.port}/v1";
                OPENAI_API_KEY="";
                OPENAI_API_CONFIGS="{'0':{'enable':true,'prefix_id':'llama.cpp','connection_type':'external'}}";

                ENABLE_PERSISTENT_CONFIG="false";
                
                ENABLE_WEB_SEARCH = "False";
            };
        };
    };
}
