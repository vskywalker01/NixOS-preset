{config, pkgs, lib, inputs, ...}:
let 
    llama-port = 8008;
    inhibitScript = pkgs.writeShellScript "llama-cpp-inhibit" ''
        set -eu

        while true; do
            loaded_models="$(
                ${pkgs.curl}/bin/curl -fsS http://localhost:${toString config.services.llama-cpp.settings.port}/v1/models |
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
    config = lib.mkIf (config.services.llama-cpp.enable) {
        services.llama-cpp = {
            package = pkgs.llama-cpp-vulkan;
            settings.sleep-idle-seconds = 300;
            settings.models-preset = (pkgs.formats.ini { }).generate "models-preset.ini" {
                "Qwen3.5-9B" = {
                    hf-repo = "unsloth/Qwen3.5-9B-GGUF";
                    hf-file = "Qwen3.5-9B-Q4_K_M.gguf";
                    ctx-size = "32768";
                    flash-attn = "on";
                    cache-type-k = "q8_0";
                    cache-type-v = "q8_0";
                    n-gpu-layers = "999";
                    temp = "1.0";
                    repeat-penalty = "1.0";
                    top-p = "0.95";
                    top-k = "0.80";
                    min-p = "0.0";
                };

                "Qwen3.5-4B" = {
                    hf-repo = "unsloth/Qwen3.5-4B-GGUF";
                    hf-file = "Qwen3.5-4B-Q6_K.gguf";
                    ctx-size = "131072";
                    flash-attn = "on";
                    cache-type-k = "q8_0";
                    cache-type-v = "q8_0";
                    n-gpu-layers = "999";
                    temp = "1.0";
                    repeat-penalty = "1.0";
                    top-p = "0.95";
                    top-k = "0.80";
                    min-p = "0.0";
                };
                "Gemma-4-E4B" = {
                    hf-repo = "unsloth/gemma-4-E4B-it-qat-GGUF";
                    hf-file = "gemma-4-E4B-it-qat-UD-Q4_K_XL.gguf";
                    ctx-size = "131072";
                    flash-attn = "on";
                    cache-type-k = "q8_0";
                    cache-type-v = "q8_0";
                    spec-type = "draft-mtp";
                    spec-draft-n-max = "4";

                    n-gpu-layers = "999";
                    temp = "0.8";
                    repeat-penalty = "1.0";
                    top-p = "0.95";
                    top-k = "40";
                    min-p = "0.0";
                };

                "miniCPM5-2B" = {
                    hf-repo = "openbmb/MiniCPM5-2B-GGUF";
                    hf-file = " MiniCPM5-2B-Q8_0.gguf ";
                    ctx-size = "65536";
                    flash-attn = "on";
                    n-gpu-layers = "999";
                    cache-type-k = "q8_0";
                    cache-type-v = "q5_0";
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
