# ══════════════════════════════════════════════════════════════════════
# Feature: llm — every NPU and LLM runtime for Strix Halo (gfx1151 GPU + XDNA2 NPU)
# NEW. Import `llm` next to `msS1Max`.
#
# The heavy packages come from nix-strix-halo's own flake outputs (built against
# its own nixpkgs), not from its overlay applied to our 26.05 nixpkgs. That way
# they match cache.hellas.ai and download instead of compiling for hours.
#
# CHANGED (2026-12-06, first build on tempest): the big serving stacks are now
# switches under `llm.servers`, all OFF by default. nix-strix-halo's CI does not
# build or cache them, so each one compiles locally (hours), and SGLang failed:
# `sglang-kernel-gfx1151-0.4.7` → "RuntimeError: Error compiling objects for extension".
# Turn one on at a time in the host (e.g. `llm.servers.vllm = true;`), or try one
# without rebuilding:  nix run github:hellas-ai/nix-strix-halo#vllm-rocm -- --help
# ══════════════════════════════════════════════════════════════════════
{ inputs, moduleWithSystem, ... }: {
  flake.nixosModules.llm = moduleWithSystem ({ inputs', ... }: { config, lib, pkgs, ... }:
    let
      sh = inputs'.nix-strix-halo.packages;
      cfg = config.llm;

      # Several llama.cpp builds ship the same binary names (llama-server, llama-cli…).
      # This gives one build's binaries a suffix so both stay usable: llama-server-rocm.
      suffixBins = suffix: pkg: pkgs.runCommand "${pkg.pname or pkg.name}-${suffix}-bins" { } ''
        mkdir -p $out/bin
        for f in ${pkg}/bin/*; do ln -s "$f" "$out/bin/$(basename "$f")-${suffix}"; done
      '';
    in {

      # ── nix-strix-halo modules ───────────────────────────────────────
      # (default is imported by msS1Max, which also sets the GPU memory; import each module only once)
      imports = [
        inputs.nix-strix-halo.nixosModules.fastflowlm   # NPU server + iommu=pt
        inputs.nix-strix-halo.nixosModules.rpc-server   # llama.cpp RPC workers (multi-box)
        inputs.nix-strix-halo.nixosModules.npu-exporter # NPU Prometheus metrics
        inputs.nix-strix-halo.nixosModules.smu-exporter # GPU/SoC power Prometheus metrics
      ];

      # ── Options: optional serving stacks (compiled locally) ── NEW ────
      options.llm.servers = {
        vllm = lib.mkEnableOption "vLLM (vllm-rocm; compiles locally, not in the cache)";
        sglang = lib.mkEnableOption "SGLang (sglang-rocm; FAILS to build at the current nix-strix-halo lock)";
        mlx = lib.mkEnableOption "MLX with the ROCm backend (mlx-rocm; compiles locally)";
        ds4 = lib.mkEnableOption "DwarfStar 4 (ds4-rocm; compiles locally)";
      };

      config = {
        # ── State kept across reboots (tmpfs root) ── NEW: per-feature persistence
        persist.directories = [
          "/models"                                           # shared model store (FastFlowLM, GGUF files)
          { directory = "/var/lib/private"; mode = "0700"; }  # Ollama models (DynamicUser state)
          "/var/lib/fastflowlm"
        ];

        # ── Binary cache for the packages below ────────────────────────
        # Third-party cache: you trust hellas.ai's signing key for these builds.
        # Without it everything still works, but more of it builds from source.
        nix.settings = {
          extra-substituters = [ "https://cache.hellas.ai" ];
          extra-trusted-public-keys = [ "cache.hellas.ai-1:PYolh95U/Ms5fKE+NQTcNZUHyEv4QikaNocg9I9iy0g=" ];
        };

        # ── Runtimes and tools (on PATH) ───────────────────────────────
        environment.systemPackages = [
          # LLM inference on the GPU
          sh.llama-cpp-vulkan                    # llama-server, llama-cli… (Vulkan: best token speed on gfx1151)
          (suffixBins "rocm" sh.llama-cpp-rocm)  # llama-server-rocm, llama-cli-rocm… (HIP/ROCm)
          # ROCm 10 SDK and Python ML stack (TheRock)
          sh.therock-rocm                        # hipcc, rocminfo, rocBLAS…
          sh.therock-python                      # python with ROCm torch/triton (comes first, so `python` is this one)
          sh.therock-amdsmi                      # amd-smi
          # NPU (XDNA2)
          sh.fastflowlm                          # `flm`: LLMs on the NPU
          sh.xrt-amdxdna                         # XRT runtime + amdxdna plugin (`xrt-smi`)
          sh.mlir-aie-env                        # IRON / MLIR-AIE: write your own NPU kernels
          # Monitoring
          sh.amdtop                              # CPU + GPU + NPU in one TUI
        ]
        # CHANGED: optional serving stacks (see the header)
        ++ lib.optional cfg.servers.vllm sh.vllm-rocm     # vLLM, OpenAI-compatible server
        ++ lib.optional cfg.servers.sglang sh.sglang-rocm # SGLang
        ++ lib.optional cfg.servers.mlx sh.mlx-rocm       # MLX
        ++ lib.optional cfg.servers.ds4 sh.ds4-rocm;      # DwarfStar 4

        # ── Services ───────────────────────────────────────────────────
        services = {
          # Ollama on the GPU. Local only (127.0.0.1:11434); models download on `ollama pull`.
          ollama = {
            enable = true;
            package = pkgs.ollama-rocm;
            rocmOverrideGfx = "11.5.1";
          };

          # Web chat UI for Ollama/OpenAI servers. Off: it's a large closure. Enable to
          # get http://127.0.0.1:8080 (set OLLAMA_BASE_URL in its environment if needed).
          open-webui.enable = lib.mkDefault false;

          # FastFlowLM NPU server (OpenAI API on 127.0.0.1:52625). Off until a model is
          # pulled: `sudo -u fastflowlm env FLM_MODEL_PATH=/models/flm flm pull llama3.2:1b`
          fastflowlm.enable = lib.mkDefault false;

          # Metrics exporters (need a node exporter / Prometheus to be useful)
          strix-halo.npu-exporter.enable = lib.mkDefault false;
          strix-halo.smu-exporter.enable = lib.mkDefault false;

          # llama.cpp RPC worker, to split big models across several boxes:
          # llama-cpp-rpc-servers.gpu0 = { enable = true; host = "0.0.0.0"; port = 50052; };
        };

        # Clustering over USB4 (RDMA). Off; see nix-strix-halo thunderbolt-ibverbs.
        hardware.thunderbolt-ibverbs.enable = lib.mkDefault false;

        # ── Model storage ──────────────────────────────────────────────
        # /models is shared by the render group (GPU/NPU users) and FastFlowLM.
        systemd.tmpfiles.settings."10-models" = {
          "/models".d = { user = "root"; group = "render"; mode = "2775"; };
          "/models/flm".d = { user = "root"; group = "render"; mode = "2775"; };
        };
      };
    });
}
