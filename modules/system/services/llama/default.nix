{config, pkgs, lib, inputs, ...}:
let 
    llama-port = 8008;
    inhibitScript = pkgs.writeShellScript "llama-cpp-inhibit" ''
        set -eu

        while true; do
            loaded_models="$(
                ${pkgs.curl}/bin/curl -fsS http://localhost:${toString llama-port}/v1/models |
                ${pkgs.jq}/bin/jq -r '.data[] | select(.status.value == "loaded") | .id'
            )"
            if [[ -n "$loaded_models" ]]; then
                if ! ${pkgs.procps}/bin/pgrep -f "systemd-inhibit.*llama-cpp" >/dev/null; then
                    ${pkgs.systemd}/bin/systemd-inhibit \
                    --what=sleep \
                    --who="llama-cpp" \
                    --why="There are one or more models currently active" \
                    ${pkgs.coreutils}/bin/sleep infinity &
                fi
            else
                ${pkgs.procps}/bin/pkill -f "systemd-inhibit.*llama-cpp" || true  
            fi

            sleep 60
        done
    '';



in {
    imports = [
        ./proxy.nix
    ];
    config = lib.mkIf (config.services.open-webui.enable) {
        services.llama-cpp = {
            enable = true;
            package = pkgs.llama-cpp-vulkan;
            settings.port = llama-port;
            settings.sleep-idle-seconds = 300;
            settings.models-preset = (pkgs.formats.ini { }).generate "models-preset.ini" {
                "Ornith-1.5-9B" = {
                    hf-repo = "ornith-ai/Ornith-1.5-9B-GGUF";
                    hf-file = "Ornith-1.5-9B-Q4_K_M.gguf";
                    temp = "1.0";
                    ctx-size = "32768";

                    repeat-penalty = "1.0";
                    presence-penalty = "1.5";
                    top-p = "0.95";
                    min-p = "0.0";
                    top-k = "20";
                };
                "Qwen3.5-4B" = {
                    hf-repo = "unsloth/Qwen3.5-4B-GGUF";
                    hf-file = "Qwen3.5-4B-Q4_K_M.gguf";
                    ctx-size = "32768";

                    temp = "1.0";
                    repeat-penalty = "1.0";
                    top-p = "0.95";
                    top-k = "0.80";
                    min-p = "0.0";
                    presence-penalty = "1.5";
                };
                "miniCPM5-2B" = {
                    hf-repo = "openbmb/MiniCPM5-2B-GGUF";
                    hf-file = " MiniCPM5-2B-Q8_0.gguf ";
                    ctx-size = "32768";

                    temp = "1.0";
                    top-p = "0.95";
                    min-p = "0.0";
                    jinja = "true";

                    
                };
            };
        };
        systemd.services.llama-cpp = {
            environment = {
                XDG_CACHE_HOME = "/var/cache/llama-cpp";
                MESA_SHADER_CACHE_DIR = "/var/cache/llama-cpp";
            };
        };
        #enabling open-webui for chatbots
        services.open-webui = {
            host = "0.0.0.0";
            environment = {
                ENABLE_OLLAMA_API="false";

                OPENAI_API_BASE_URL="http://127.0.0.1:${toString llama-port}/v1";
                OPENAI_API_KEY="";
                OPENAI_API_CONFIGS="{'0':{'enable':true,'prefix_id':'llama.cpp','connection_type':'external'}}";

                ENABLE_PERSISTENT_CONFIG="false";
                
                ENABLE_WEB_SEARCH = "False";
            };
        };

        systemd.services.llama-cpp-inhibit = {
              description = "Llama-cpp sleep inhibitor";
              wantedBy = [ "llama-cpp.service" ];
              after = [
                    "llama-cpp.service"
              ];
              serviceConfig = {
                    User = "root";
                    ExecStart = inhibitScript;
                    Restart = "always";
              };
        };
    };
}
