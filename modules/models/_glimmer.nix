# Muse Glimmer 1.5 30B Abliterated — Nu0p's INT4 GGUF served by Splash with
# DFlash2, images, video, and a 651K context within the 26G memory budget. Keep
# the endpoint stable for OpenCode and OmniRoute. Default reasoning to medium
# when a request leaves effort unset (xhigh burns tokens on trivial prompts).
{ ... }:
{
  enabled = true;
  logName = "muse-glimmer";
  args = [
    "--model"
    "Nu0p/Muse-Glimmer-1.5-30B-Abliterated-GGUF:INT4-Q4_K"
    "--port"
    "8100"
    "--host"
    "0.0.0.0"
    "--allowed-host"
    "studio-ts.toyger-bass.ts.net"
    "--allowed-host"
    "100.97.251.105"
    "--allowed-host"
    "192.168.1.10"
    "--no-webui"
    "--max-memory"
    "26G"
    "--max-context"
    "651153"
    "--kv-format"
    "int8"
    "--activations"
    "auto"
    "--max-cache-disk"
    "8G"
    "--idle-release"
    "off"
    "--served-model-name"
    "glimmer_1_5"
    "--default-reasoning-effort"
    "medium"
  ];
}
