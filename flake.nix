{
  description = "Regression suite for AI agent instructions, scripts, hooks and MCP servers";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forEachSystem =
        function: nixpkgs.lib.genAttrs supportedSystems (system: function nixpkgs.legacyPackages.${system});
      promptfooWithoutNode24DatabaseCrash =
        pkgs:
        pkgs.promptfoo.override {
          buildNpmPackage = pkgs.buildNpmPackage.override { nodejs = pkgs.nodejs_22; };
        };
    in
    {
      packages = forEachSystem (pkgs: rec {
        agent-evals = pkgs.callPackage ./nix/package.nix {
          promptfoo = promptfooWithoutNode24DatabaseCrash pkgs;
        };
        default = agent-evals;
      });

      devShells = forEachSystem (pkgs: {
        default = pkgs.mkShell {
          packages = [
            pkgs.nodejs_22
            (promptfooWithoutNode24DatabaseCrash pkgs)
          ];
        };
      });
    };
}
