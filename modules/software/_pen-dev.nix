pkgs:
let
  pname = "pen-dev";
  version = "1.2.27";
  # The download URL is unpinned ("latest"), so upstream replaces the file in
  # place on every release. When the hash goes stale, check the version from
  # `X-AppImage-Version` in the AppImage's pen.desktop and refresh with:
  #   nix store prefetch-file --json https://pen.dev/download/Pen-linux-x86_64.AppImage
  src = pkgs.fetchurl {
    url = "https://pen.dev/download/Pen-linux-x86_64.AppImage";
    hash = "sha256-jeXzHuafDQixar7M3WpTiCuRvW4p9b5dCf4IaB7rsNU=";
  };
  appimageContents = pkgs.appimageTools.extract { inherit pname version src; };
in
pkgs.appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    ln -s ${appimageContents}/resources/app.asar.unpacked/out/mcp-server-linux-x64 \
      $out/bin/pen-dev-mcp
    install -Dm644 ${appimageContents}/pen.desktop $out/share/applications/pen.desktop
    substituteInPlace $out/share/applications/pen.desktop \
      --replace-fail 'Exec=AppRun' 'Exec=pen-dev'
    install -Dm644 ${appimageContents}/pen.png $out/share/icons/hicolor/512x512/apps/pen.png
  '';
}
