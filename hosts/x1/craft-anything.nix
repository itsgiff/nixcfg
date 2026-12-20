# Craft Anything: studies a website, app or game and has a coding agent
# (Claude Code) build your own version (github.com/storytold/craft-anything).
# Not in nixpkgs, so wrap the release AppImage, as for artcraft.nix. The
# AppImage holds both programs: `craft-anything` (the app) and, through its
# --cli switch, `craft-anything-cli` (the CLI and MCP server). This copy can't
# update itself from the Nix store. The Mac gets the same app from the
# `craft-anything` cask. To update: change version, set hash = lib.fakeHash,
# build, and copy the real hash from the error.
{ lib, appimageTools, fetchurl, runtimeShell }:

let
  pname = "craft-anything";
  version = "0.7.0";

  src = fetchurl {
    url = "https://github.com/storytold/craft-anything/releases/download/v${version}/craft-anything-${version}-linux-x86_64.AppImage";
    hash = "sha256-YnHLUmD5PA0cjop4u/YlI0fPc/WeInNMjhkF5IJlWGQ=";
  };

  # Unpacked AppImage, for its .desktop file and icons
  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # The AppImage's entry already runs `craft-anything`, the wrapper in $out/bin.
  # Its desktop file says `Exec=craft-anything`, so it works as shipped.
  extraInstallCommands = ''
    install -Dm444 ${contents}/usr/share/applications/ai.storyteller.craft-anything.desktop -t $out/share/applications
    # Icons at every size the AppImage ships (16 to 512 px, and SVG)
    mkdir -p $out/share
    cp -r ${contents}/usr/share/icons $out/share/
    # The AppImage's entry runs the CLI when its first argument is --cli
    cat > $out/bin/craft-anything-cli <<CLI
    #!${runtimeShell}
    exec $out/bin/craft-anything --cli "\$@"
    CLI
    chmod +x $out/bin/craft-anything-cli
  '';

  meta = {
    description = "Study how software works, then build your own version";
    homepage = "https://getartcraft.com/apps/craft-anything";
    license = with lib.licenses; [ mit asl20 ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "craft-anything";
  };
}
