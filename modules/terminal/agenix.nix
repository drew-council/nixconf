# Secrets are age files in ../../secrets, declared with `age.secrets` in the
# Home Manager module that uses them and decrypted by a user service.
# Every host shares one post-quantum identity (ML-KEM-768 + X25519),
# kept in 1Password and copied to disk once by `agenix-identity`,
# so activation never needs 1Password or the network.
# The ssh machine key from ./git.nix remains only to read
# files encrypted before the post-quantum migration.
{ inputs, ... }:
{
  flake.modules.homeManager.terminal =
    { config, pkgs, ... }:
    let
      inherit (import ./_vcs-settings.nix { inherit config pkgs; }) machineKey;
      agenix = inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default;
      pqKey = "${config.xdg.configHome}/age/identity-pq.txt";

      # Copies the shared identity to disk if missing and prints its recipient.
      # `--init` first generates it and stores it in 1Password.
      # It uses the system `op` so the desktop app can approve it.
      agenixIdentity = pkgs.writeShellApplication {
        name = "agenix-identity";
        runtimeInputs = [
          config.age.package
          pkgs.jq
        ];
        text = ''
          op_() { op --account L23KMYOBNVHLPGSIPDX7BAQ5LA "$@"; }
          key="${pqKey}"

          if [ "''${1-}" = "--init" ]; then
            if op_ item get agenix --vault opnix >/dev/null 2>&1; then
              echo "1Password item opnix/agenix already exists." >&2
              exit 1
            fi
            umask 077
            template=$(mktemp)
            trap 'rm -f "$template"' EXIT
            age-keygen -pq 2>/dev/null | grep '^AGE-SECRET-KEY' |
              jq -R '{title: "agenix", category: "PASSWORD", fields: [{id: "password", label: "password", purpose: "PASSWORD", type: "CONCEALED", value: .}]}' >"$template"
            op_ item create --vault opnix --template "$template" >/dev/null
          fi

          if [ ! -e "$key" ]; then
            (umask 077 && mkdir -p "$(dirname "$key")" && op_ read --out-file "$key" "op://opnix/agenix/password" >/dev/null)
          fi
          age-keygen -y "$key"
        '';
      };
    in
    {
      imports = [ inputs.agenix.homeManagerModules.default ];

      # agenix skips identities that are missing or unreadable.
      age.identityPaths = [
        pqKey
        machineKey
      ];

      home.packages = [
        agenix
        agenixIdentity
        config.age.package
      ];
      # The CLI only tries ~/.ssh/id_ed25519 and id_rsa by default.
      home.shellAliases.agenix = "agenix -i ${pqKey} -i ${machineKey}";
    };
}
