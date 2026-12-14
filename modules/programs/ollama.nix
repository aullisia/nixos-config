{ den, ... }:
{
  den.aspects.ollama.nixos =
    { pkgs, lib, config, ... }:
    let
      cfg = config.ollama-local;
      pkgFor =
        accel:
        {
          cpu = pkgs.ollama;
          cuda = pkgs.ollama-cuda;
          rocm = pkgs.ollama-rocm;
          vulkan = pkgs.ollama-vulkan;
        }.${accel};
    in
    {
      options.ollama-local = {
        acceleration = lib.mkOption {
          type = lib.types.enum [ "cpu" "cuda" "rocm" "vulkan" ];
          default = "cpu";
          description = "Hardware acceleration for the main Ollama instance (CPU uses system RAM).";
        };

        cpuInstance = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Run an extra CPU-only Ollama instance for large RAM-loaded models alongside a GPU instance.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 11435;
            description = "Port for the CPU-only Ollama instance.";
          };

          modelsDir = lib.mkOption {
            type = lib.types.str;
            default = "/var/lib/ollama-models-cpu";
            description = "Model directory for the CPU-only Ollama instance.";
          };
        };
      };

      config = {
        services.ollama = {
          enable = true;
          user = "ollama";
          group = "ollama";
          modelsDir = "/var/lib/ollama-models";
          package = pkgFor cfg.acceleration;
          environmentVariables = lib.mkIf (cfg.acceleration == "cpu") {
            # Prefer RAM/CPU execution; speed is not a priority.
            OLLAMA_NUM_GPU = "0";
          };
        };

        # Optional second instance: CPU/RAM only, so you can pin big models here
        # while keeping the main (e.g. GPU) instance on the default port.
        systemd.services.ollama-cpu = lib.mkIf cfg.cpuInstance.enable {
          description = "Ollama (CPU/RAM-only instance)";
          wantedBy = [ "multi-user.target" ];
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          environment = {
            HOME = "/var/lib/ollama-cpu";
            OLLAMA_MODELS = cfg.cpuInstance.modelsDir;
            OLLAMA_HOST = "127.0.0.1:${toString cfg.cpuInstance.port}";
            OLLAMA_NUM_GPU = "0";
          };
          serviceConfig = {
            ExecStart = "${pkgs.ollama}/bin/ollama serve";
            User = "ollama";
            Group = "ollama";
            Restart = "always";
            RestartSec = 3;
            StateDirectory = [ "ollama-cpu" ];
            WorkingDirectory = "/var/lib/ollama-cpu";
          };
        };

        # Ensure model dirs exist with correct ownership (impermanence bind-mounts
        # can come up root-owned on a fresh system).
        systemd.tmpfiles.rules =
          [
            "d /var/lib/ollama-models 0755 ollama ollama -"
          ]
          ++ lib.optionals cfg.cpuInstance.enable [
            "d ${cfg.cpuInstance.modelsDir} 0755 ollama ollama -"
            "d /var/lib/ollama-cpu 0755 ollama ollama -"
          ];
      };
    };
}
