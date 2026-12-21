{config, pkgs, lib, inputs, ...}:
{
    imports = [
        ./proxy.nix
    ];
    config = lib.mkIf (config.services.open-webui.enable) {
        services.open-webui = {
            host = "0.0.0.0";
            environment = {
                ENABLE_OLLAMA_API="false";

                OPENAI_API_BASE_URL="http://127.0.0.1:${toString config.services.llama-cpp.settings.port}/v1";
                OPENAI_API_KEY="";
                OPENAI_API_CONFIGS="{'0':{'enable':true,'prefix_id':'llama.cpp','connection_type':'external'}}";

                ENABLE_PERSISTENT_CONFIG="false";
                
                ENABLE_WEB_SEARCH = "False";
            };
        };
    };
}
