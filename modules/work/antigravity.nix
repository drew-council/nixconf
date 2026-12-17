{ inputs, ... }:
let
  # The system profile, reachable without /run.
  sw = "/etc/current-system-sw";
in
{
  # agy runs agent commands in a namespace sandbox that mounts /etc and /nix/store
  # but not /run, so /run/current-system/sw is gone inside it.
  # That drops every system-only tool (grep, sed, find, ...) from PATH,
  # and nix-ld cannot find its loader, so downloaded binaries like Bazel fail.
  # Expose the same profile under /etc, which switches atomically like /run does.
  flake.modules.nixos.work =
    { config, lib, ... }:
    {
      environment.etc."current-system-sw".source = config.system.path;

      # Last, so normal sessions still resolve through /run/current-system/sw.
      environment.profiles = lib.mkOrder 1600 [ sw ];

      environment.sessionVariables = lib.mkIf config.programs.nix-ld.enable {
        NIX_LD = lib.mkForce "${sw}/share/nix-ld/lib/ld.so";
        NIX_LD_LIBRARY_PATH = lib.mkForce "${sw}/share/nix-ld/lib";
      };
    };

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
