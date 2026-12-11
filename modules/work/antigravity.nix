{ inputs, ... }:
{
  flake.modules.homeManager.work =
    { lib, pkgs, ... }:
    let
      antigravity-cli = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli;

      # Nix owns the binary, so the CLI must not replace itself.
      # `agy acp` omits `/nix/store` and Nix profile paths from its `sbox` allowlist,
      # causing `execve("/proc/self/exe")` to fail with ENOENT on the Nix ELF interpreter.
      agy = pkgs.writeShellScriptBin "agy" ''
        export AGY_CLI_DISABLE_AUTO_UPDATE=1
        ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
          if [[ "''${1-}" == acp ]]; then
            shift
            extra_args=(--add-dir /nix/store)
            user_name="''${USER:-$(id -un)}"
            for dir in "$HOME/.nix-profile" "/etc/profiles/per-user/$user_name" /run/current-system/sw; do
              if [[ -e "$dir" ]]; then
                extra_args+=(--add-dir "$dir")
              fi
            done
            exec ${lib.getExe antigravity-cli} acp "''${extra_args[@]}" "$@"
          fi
        ''}
        exec ${lib.getExe antigravity-cli} "$@"
      '';
    in
    {
      home.packages = [ agy ];
    };
}
