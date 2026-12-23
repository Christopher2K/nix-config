{ homeDirectory }:
let
  modelDirectory = "${homeDirectory}/Models/Qwen4-Heretic";
in
{
  # Disabled: Qwen stays in OpenCode as a fallback, but only one large local
  # model may have a launchd service while Glimmer is being evaluated.
  enabled = false;
  logName = "qwen4-splash";
  args = [
    "--model"
    "local/qwen4-heretic"
    "--model-dir"
    "${modelDirectory}/Qwen4-35B-A3B-Heretic-IQ4_XS.gguf"
    "--mmproj"
    "${modelDirectory}/mmproj-Qwen4-35B-A3B-Heretic-BF16.gguf"
    "--draft-model"
    "${modelDirectory}/DFlash2"
    "--port"
    "8099"
    "--no-webui"
    "--max-memory"
    "26G"
    # NVFP4 KV keeps a 512K context below the measured 653K resident-token
    # capacity without SSD decode spill.
    "--max-context"
    "512K"
    "--kv-format"
    "nvfp4"
    "--max-cache-disk"
    "8G"
    "--idle-release"
    "off"
    "--served-model-name"
    "qwen4-her-35b-a3b"
  ];
}
