# ArtCraft Studio: AI image and video creation (github.com/storytold/artcraft,
# getartcraft.com). Not in nixpkgs, so wrap the release AppImage, as for
# yogurt.nix. The AppImage bundles its own WebKitGTK. The Mac gets the same
# app from the `artcraft` cask. To update: change version, set
# hash = lib.fakeHash, build, and copy the real hash from the error.
{ lib, appimageTools, fetchurl }:

let
  pname = "artcraft";
  version = "0.41.1";

  src = fetchurl {
    url = "https://github.com/storytold/artcraft/releases/download/artcraft-v${version}/artcraft-${version}-linux-x86_64.AppImage";
    hash = "sha256-uzJle26B6OR9pEyk52SxrxTXfYaQskiiY6Ss0SGLfS0=";
  };

  # Unpacked AppImage, for its .desktop file and icon
  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # The AppImage's entry already runs `artcraft`, the wrapper in $out/bin
  extraInstallCommands = ''
    install -Dm444 ${contents}/usr/share/applications/ArtCraft.desktop $out/share/applications/artcraft.desktop
    # Icons at every size the AppImage ships (32 to 256 px)
    mkdir -p $out/share
    cp -r ${contents}/usr/share/icons $out/share/
  '';

  meta = {
    description = "AI image and video creation studio";
    homepage = "https://getartcraft.com";
    license = with lib.licenses; [ mit asl20 ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "artcraft";
  };
}
