{
  inputs,
  config,
  ...
}:
let
  helpers = config.flake.helpers;
in
{
  flake.modules.homeManager.storage = helpers.mkHybrid {
    linux =
      { pkgs, ... }:
      {
        home.packages = [ ];
      };
  };

  flake.modules.darwin.storage = {
    homebrew.casks = [
      "cyberduck"
      "transmission"
    ];
  };
}
