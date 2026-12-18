# Watches the upstreams of forks that carry a `drew/local-patches` branch.
# A new upstream release starts a T3 Code thread in the fork's checkout,
# which rebases the patches in a worktree and waits for approval to push.
{
  flake.modules.homeManager.fork-release-watch =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # Each fork is a flake input, checked out in ~/personal as a T3 Code project.
      # `skill` is the rebase skill on its patch branch.
      forks =
        lib.mapAttrsToList
          (
            name: fork:
            fork
            // {
              inherit name;
              fork = "drew-council/${name}";
              branch = "drew/local-patches";
              path = "${config.home.homeDirectory}/personal/${name}";
            }
          )
          {
            gh-stack = {
              upstream = "github/gh-stack";
              skill = ".pi/skills/rebase-local-patches/SKILL.md";
            };
            t3code = {
              upstream = "pingdotgg/t3code";
              skill = ".agents/skills/rebase-local-patches/SKILL.md";
            };
            tuicr = {
              upstream = "agavra/tuicr";
              skill = ".pi/skills/rebase-local-patches/SKILL.md";
            };
          };

      watch = pkgs.writers.writeNuBin "fork-release-watch" {
        makeWrapperArgs = [
          "--prefix"
          "PATH"
          ":"
          (lib.makeBinPath [
            pkgs.gh
            pkgs.git
            pkgs.t3code
          ])
          "--add-flags"
          (pkgs.writeText "forks.json" (builtins.toJSON forks))
        ];
      } (builtins.readFile ./watch.nu);
    in
    {
      # Also a command: `fork-release-watch --dry-run`,
      # or `--only <name> --force` to start a thread by hand.
      home.packages = [ watch ];

      systemd.user.services.fork-release-watch = {
        Unit.Description = "Start T3 Code threads for new upstream releases of forks";
        Service = {
          Type = "oneshot";
          ExecStart = lib.getExe watch;
        };
      };
      systemd.user.timers.fork-release-watch = {
        Unit.Description = "Hourly check for upstream releases of forks";
        Timer = {
          OnCalendar = "hourly";
          Persistent = true;
        };
        Install.WantedBy = [ "timers.target" ];
      };
    };
}
