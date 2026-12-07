{
  flake.modules.homeManager.desktop-linux =
    { pkgs, ... }:
    let
      # Discord 1.0.171 dropped the legacy module updater.
      # With no usable updater on Linux,
      # the bootstrap finds modules only via build_info.json's localModulesRoot,
      # which nixpkgs does not set.
      unwrapped = pkgs.discord.unwrappedDiscord.overrideAttrs (old: {
        nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.jq ];
        postInstall = (old.postInstall or "") + ''
          info=$out/opt/Discord/resources/build_info.json
          jq --arg root "$out/opt/Discord/modules" \
            '. + {disableUpdater: true, localModulesRoot: $root}' \
            "$info" > build_info.json
          mv build_info.json "$info"
        '';
      });
      discord = pkgs.discord.override { unwrappedDiscord = unwrapped; };
    in
    {
      home.packages = [ discord ];
    };
}
