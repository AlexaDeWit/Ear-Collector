{
  description = "Ear Collector's check toolchain: run scripts/check.sh inside nix develop";

  # A release whose StyLua and lua-language-server match the pins in
  # scripts/setup-tools.sh. The shell refuses to build when they stop matching.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;
      # nixpkgs 26.11 has no x86_64-darwin.
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      # scripts/setup-tools.sh, which CI and cloud sessions run, holds every pin.
      setupTools = builtins.readFile ./scripts/setup-tools.sh;
      pin = name: builtins.head (builtins.match ".*\n${name}=\"([^\"]*)\".*" setupTools);
      github =
        owner: repo: rev:
        builtins.fetchTree {
          type = "github";
          inherit owner repo rev;
        };
      wowApi = github "Ketho" "vscode-wow-api" (pin "WOW_API_COMMIT");
      wowUiSource = github "Gethe" "wow-ui-source" (pin "WOW_UI_SOURCE_COMMIT");

      devShell =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          lua = pkgs.lua5_1;

          pinned =
            pkg: name:
            assert lib.assertMsg (pkg.version == pin name)
              "scripts/setup-tools.sh pins ${pkg.pname} ${pin name}, but flake.lock has ${pkg.version}. Move nixpkgs in flake.lock to a revision with ${pin name}.";
            pkg;

          # CI's apt-get installs Ubuntu 24.04's luacheck, one release behind
          # nixpkgs, whose 1.2.0 can warn where CI doesn't. busted stays at
          # nixpkgs' 2.3.0 (CI has 2.2.0): 2.2.0's rockspec wants lua_cliargs
          # 3.0 exactly, and the specs pass under both.
          luacheck = pkgs.lua51Packages.luacheck.overrideAttrs {
            version = "1.1.2";
            knownRockspec =
              (pkgs.fetchurl {
                url = "mirror://luarocks/luacheck-1.1.2-1.rockspec";
                sha256 = "11p7kf7v1b5rhi3m57g2zqwzmnnp79v76gh13b0fg2c78ljkq1k9";
              }).outPath;
            src = pkgs.fetchFromGitHub {
              owner = "lunarmodules";
              repo = "luacheck";
              tag = "v1.1.2";
              hash = "sha256-AUEHRuldlnuxBWGRzcbjM4zu5IBGfbNEUakPmpS4VIo=";
            };
            # nixpkgs patches 1.2.0 for Lua 5.5, which this shell doesn't use.
            patches = [ ];
          };

          # scripts/check.sh calls Lua by its Debian names.
          debianNames = pkgs.runCommand "lua5.1-debian-names" { } ''
            mkdir -p $out/bin
            ln -s ${lua}/bin/lua $out/bin/lua5.1
            ln -s ${lua}/bin/luac $out/bin/luac5.1
          '';
        in
        pkgs.mkShellNoCC {
          packages = [
            lua
            debianNames
            luacheck
            pkgs.lua51Packages.busted
            (pinned pkgs.stylua "STYLUA_VERSION")
            (pinned pkgs.lua-language-server "LUALS_VERSION")
            (lib.getBin pkgs.libxml2)
            pkgs.jq
          ];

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
            ear_collector_link ${wowApi} "$ear_collector_cache/wow-api"
            ear_collector_link ${wowUiSource} "$ear_collector_cache/wow-ui-source"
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
