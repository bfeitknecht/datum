{
  # The tools for this repository: `nix develop`, or direnv (`.envrc`).
  description = "datum: a weekly almanac of jazz harmony for 2027, on paper and on screen";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      # One formatter per file type (treefmt.toml). `nix fmt`, `just fmt`, CI
      # and Zed's format on save all run this, so the output is the same.
      treefmt =
        pkgs:
        pkgs.writeShellApplication {
          name = "treefmt";
          runtimeInputs = [
            pkgs.typstyle
            pkgs.ruff
            pkgs.nixfmt
            pkgs.prettier
            pkgs.taplo
            pkgs.just
          ];
          text = ''exec ${pkgs.lib.getExe pkgs.treefmt} "$@"'';
        };
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShellNoCC {
          packages = [
            (treefmt pkgs)
            pkgs.typst
            # cwebp
            pkgs.libwebp
            pkgs.just
            pkgs.uv
            pkgs.ruff
            pkgs.ty
            # `just generate --fonts`
            pkgs.woff2
            # `just serve`
            pkgs.live-server
            pkgs.watchexec
          ];
          # uv uses the Python of this flake. It downloads none.
          UV_PYTHON = pkgs.lib.getExe pkgs.python314;
          UV_PYTHON_DOWNLOADS = "never";
        };
      });
      formatter = forAllSystems treefmt;
    };
}
