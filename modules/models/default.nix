{ config, ... }:
let
  username = config.flake.username;
  splashOverlay = import ../software/_splash-overlay.nix;
  splashAgent = import ./_splash-agent.nix;
  glimmer = import ./_glimmer.nix;
  qwen4 = import ./_qwen4.nix;
in
{
  # Local model serving, Studio only: Splash inference server plus the
  # Unsloth Desktop local LLM runner.
  flake.modules.darwin.models =
    { config, lib, pkgs, ... }:
    let
      homeDirectory = config.users.users.${username}.home;
      glimmerSpec = glimmer { };
      qwen4Spec = qwen4 { inherit homeDirectory; };
    in
    {
      nixpkgs.overlays = [ splashOverlay ];
      environment.systemPackages = [ pkgs.splash ];

      homebrew.casks = [
        "unsloth"
      ];

      launchd.agents = {
        muse-glimmer = lib.mkIf glimmerSpec.enabled (
          splashAgent {
            inherit
              lib
              pkgs
              username
              homeDirectory
              ;
          } glimmerSpec
        );

        qwen4-splash = lib.mkIf qwen4Spec.enabled (
          splashAgent {
            inherit
              lib
              pkgs
              username
              homeDirectory
              ;
          } qwen4Spec
        );
      };
    };
}
