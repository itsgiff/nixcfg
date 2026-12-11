# ArtCraft Launcher: installs and updates the Craft apps (DeckCraft, PDFCraft,
# PhotoCraft, WordCraft, ...) (github.com/storytold/craft-launcher). Not in
# nixpkgs, so wrap the release AppImage, as for artcraft.nix. On NixOS it puts
# each app as an AppImage in ~/Applications with a menu entry; they run through
# programs.appimage (binfmt) in configuration.nix. This copy can't update
# itself from the Nix store. The Mac gets it from the `artcraft-launcher` cask.
# To update: change version, set hash = lib.fakeHash, build, and copy the real
# hash from the error.
{ lib, appimageTools, fetchurl }:

let
  pname = "artcraft-launcher";
  version = "0.20.9";

  src = fetchurl {
    url = "https://github.com/storytold/craft-launcher/releases/download/v${version}/artcraft-launcher-${version}-linux-x86_64.AppImage";
    hash = "sha256-DpvxlK8dwRHlByDSXKvLapswPPtBYOHiaqHjJi/ZRlw=";
  };

  # Unpacked AppImage, for its .desktop file and icons
  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # The AppImage's entry already runs `artcraft-launcher`, the wrapper in $out/bin
  extraInstallCommands = ''
    install -Dm444 ${contents}/usr/share/applications/ai.storyteller.artcraft-launcher.desktop -t $out/share/applications
    # Icons at every size the AppImage ships (16 to 512 px, and SVG)
    mkdir -p $out/share
    cp -r ${contents}/usr/share/icons $out/share/
  '';

  meta = {
    description = "Installer and updater for the Craft apps";
    homepage = "https://getartcraft.com/apps";
    license = with lib.licenses; [ mit asl20 ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "artcraft-launcher";
  };
}
