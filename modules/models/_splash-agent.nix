{
  lib,
  pkgs,
  username,
  homeDirectory,
}:
# Shared launchd serviceConfig for a Splash-served model. `spec` carries the
# model-specific bits (see _glimmer.nix / _qwen4.nix): `logName` and the
# splash arguments following `serve`.
spec: {
  serviceConfig = {
    ProgramArguments = [
      "${pkgs.splash}/bin/splash"
      "serve"
    ]
    ++ spec.args;

    EnvironmentVariables = {
      HOME = homeDirectory;
      SPLASH_DATA_DIR = "${homeDirectory}/.local/share/splash";
      HF_HOME = "${homeDirectory}/.cache/huggingface";
      HF_HUB_CACHE = "${homeDirectory}/.cache/huggingface/hub";
      PATH = "/run/current-system/sw/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin";
    };

    WorkingDirectory = homeDirectory;
    UserName = username;
    GroupName = "staff";
    RunAtLoad = true;
    KeepAlive = true;
    ThrottleInterval = 10;
    StandardOutPath = "${homeDirectory}/Library/Logs/${spec.logName}.log";
    StandardErrorPath = "${homeDirectory}/Library/Logs/${spec.logName}.log";
  };
}
