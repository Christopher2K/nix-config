# Muse Glimmer 1.5 30B — Meta's INT4 GGUF served by Splash with DFlash2,
# images, video, and its full 1M context. Keep it on its own endpoint so
# either model can be selected in OpenCode.
{ ... }:
{
  enabled = true;
  logName = "muse-glimmer";
  args = [
    "--model"
    "meta-models/Muse-Glimmer-1.5-30B-GGUF:INT4-Q4_K"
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
    "1048576"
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
  ];
}
