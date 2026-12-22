# Instant implementation continuation

Preserve main and existing worker scaffold. This branch is public: generic code only. Never queue real tasks here. No connector action for repository visibility or creation was exposed; owner must make repository private or provision a separate private queue.

## Stage 1
Install-LocalAI.ps1 installs Ollama and runs a synthetic test. Qwen 3.5 4B tag is a candidate, not verified. Use -SkipModel for runtime-only installation or -Model with a verified tag. Existing Ollama processes may need a restart to inherit limits. Check ollama ps during inference and nvidia-smi for actual GPU usage. Windows execution has not been tested.

## Remaining stages
- Verify exact model tags, licenses and sizes before downloading. HF connector unavailable during review.
- Install Open WebUI in a dedicated supported Python environment; bind 127.0.0.1, retain authentication, create first admin locally, disable public signup.
- Install ComfyUI in separate environment with CUDA PyTorch; start only when needed, use low-VRAM mode and a verified quantized editing workflow. Stop/unload chat model before image jobs.
- Install Tailscale, authenticate PC and iPhone, use private Tailscale Serve to proxy only authenticated UI. No Funnel, port forwarding or public listener. Keep PC awake when remote access needed.
- Verify OMP and Strata upstream identity before installing. Preserve worker disabled until private queue verified. Use scoped GitHub credentials in OS credential store, read-only queue first, disposable workspace, no auto-merge/deploy.
- Consolidate remaining verified stages into installer after Windows smoke tests.

## Three review gates
Functionality: actual Windows startup, GPU inference, UI login, image generation/edit, phone access, synthetic queue round trip.
Hardware: one model/job at a time, 4k initial context, monitor VRAM and RAM, avoid duplicate weights, prefer 4B Q4, defer 9B and experimental models.
Security/reliability: loopback listeners, authenticated private proxy, no secrets in Git, fail closed on public queue, logs local, no automatic execution of remote instructions. Re-run bootstrap after failure; no destructive rollback. Existing services are not reconfigured live.

## Revised dual-profile plan
Everyday: existing Ollama 4B Q4 candidate, 4096 context. Advanced: candidate Qwen 4 35B-A3B GGUF via verified llama.cpp CUDA or Strata build. Exact upstream model and runtime remain unverified; no automatic download. Hugging Face is optional artifact distribution only, never a required account, API or cloud inference service.

Run Test-AdvancedModel.ps1 with local verified llama-cli and GGUF paths after unloading Ollama and closing image workloads. Start at 4k context; compare GPU layer allocations and inspect logs for correctness, speed and memory. Standard layer offload is baseline, not a claim to reproduce Strata expert placement. Test expert offload only after verifying supported flags. Do not enable advanced profile for worker until coding/tool-call and memory tests pass. If 16 GB RAM cannot fit a useful quantization, keep everyday profile and consider 32 GB RAM later.

Storage: target 100 GB free SSD, 120 GB preferred. Stage downloads; active weights, runtimes and Windows-managed page file on SSD. HDD optional for outputs, archives and backups. Existing installer Root controls logs, not Ollama weight location; explicit model storage configuration is pending. Do not duplicate weights across runtimes unnecessarily. Open WebUI should eventually connect to a loopback OpenAI-compatible advanced endpoint, with only one workload active at a time. No change to private queue requirement.
