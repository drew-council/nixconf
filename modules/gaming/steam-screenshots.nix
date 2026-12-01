{
  flake.modules.homeManager.gaming =
    { config, pkgs, ... }:
    let
      steam = "${config.xdg.dataHome}/Steam";
      out = "${config.home.homeDirectory}/Pictures/steam-screenshots";
      # Steam account ID; screenshots live under userdata/<id>/760/remote/<appid>.
      accountId = "150080785";
      link = pkgs.writers.writeNu "steam-screenshots" (builtins.readFile ./steam-screenshots.nu);
    in
    {
      systemd.user.services.steam-screenshots = {
        Unit.Description = "Link Steam screenshot folders by game name";
        Service = {
          Type = "oneshot";
          ExecStart = "${link} ${steam} ${out}";
        };
        Install.WantedBy = [ "default.target" ];
      };

      systemd.user.paths.steam-screenshots = {
        Unit.Description = "Watch for new Steam screenshot folders";
        Path.PathChanged = "${steam}/userdata/${accountId}/760/remote";
        Install.WantedBy = [ "default.target" ];
      };
    };
}
