{
  description = "Ear Collector's check toolchain: run scripts/check.sh inside nix develop";

  # Every pin. Bump one deliberately, in its own commit, and let CI confirm:
  # `nix flake update nixpkgs`, or a new rev below and then `nix flake lock`.
  # Nothing comes from a GitHub archive, which cloud sessions can't download.
  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.xz";
    # Ketho's LuaLS annotations for the WoW API (Retail engine), and every
    # client's strings in src/data/globalstring/.
    wow-api = {
      url = "git+https://github.com/Ketho/vscode-wow-api?rev=d0b5b51fac4c52c493371b9b18e66ce604ea4326&shallow=1";
      flake = false;
    };
    # Blizzard's UI source for WoW Forever 1.60.1.71037: the generated API docs
    # (the authoritative event list), UI.xsd and version.txt.
    wow-ui-source = {
      url = "git+https://github.com/Gethe/wow-ui-source?ref=forever&rev=734f065329cff4992835b01a84f210a297db91b6&shallow=1";
      flake = false;
    };
  };

  outputs =
    {
      nixpkgs,
      wow-api,
      wow-ui-source,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      # nixpkgs 26.11 has no x86_64-darwin.
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      devShell =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          lua = pkgs.lua5_1;

          # scripts/check.sh calls Lua by its versioned names, so a newer Lua
          # elsewhere on PATH can't stand in for 5.1.
          versionedNames = pkgs.runCommand "lua5.1-versioned-names" { } ''
            mkdir -p $out/bin
            ln -s ${lua}/bin/lua $out/bin/lua5.1
            ln -s ${lua}/bin/luac $out/bin/luac5.1
          '';

          # Linked at .cache/tools, so the Claude Code hooks find the tools
          # without the rest of the shell.
          tools = pkgs.buildEnv {
            name = "ear-collector-tools";
            paths = [
              lua
              versionedNames
              pkgs.lua51Packages.luacheck
              pkgs.lua51Packages.busted
              pkgs.stylua
              pkgs.lua-language-server
              (lib.getBin pkgs.libxml2)
              pkgs.jq
            ];
          };
        in
        pkgs.mkShellNoCC {
          packages = [ tools ];

          # scripts/check.sh and .luarc.json read the API data from .cache/. Each
          # link is also a GC root, so collecting garbage doesn't break it.
          shellHook = ''
            ear_collector_link() {
              [ "$(readlink "$2")" = "$1" ] && return
              rm -rf "$2"
              nix-store --add-root "$2" --realise "$1" >/dev/null
            }
            ear_collector_cache="$(git rev-parse --show-toplevel 2>/dev/null || pwd)/.cache"
            mkdir -p "$ear_collector_cache"
            ear_collector_link ${wow-api} "$ear_collector_cache/wow-api"
            ear_collector_link ${wow-ui-source} "$ear_collector_cache/wow-ui-source"
            ear_collector_link ${tools} "$ear_collector_cache/tools"
            unset -f ear_collector_link
            unset ear_collector_cache
          '';
        };
    in
    {
      devShells = lib.genAttrs systems (system: {
        default = devShell system;
      });
    };
}
