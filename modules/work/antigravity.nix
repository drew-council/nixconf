{ inputs, ... }:
{
  flake.modules.homeManager.work =
    { lib, pkgs, ... }:
    let
      antigravity-cli = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli;

      # Nix owns the binary, so the CLI must not replace itself.
      agy = pkgs.writeShellScriptBin "agy" ''
        export AGY_CLI_DISABLE_AUTO_UPDATE=1
        exec ${lib.getExe antigravity-cli} "$@"
      '';
    in
    {
      home.packages = [ agy ];
    };
}
