{
  lib,
  stdenvNoCC,
  callPackage,
  nodejs_22,
  makeBinaryWrapper,
  bubblewrap,
  socat,
  withModelClients ? true,
}:
let
  nodeModules = callPackage ./node-modules.nix { };
  lockFile = ../package-lock.json;

  compilerModules = nodeModules {
    inherit lockFile;
    includeDevelopment = true;
    includePlatformBinary = lib.hasPrefix "node_modules/@typescript/";
  };

  runtimeModules = nodeModules {
    inherit lockFile;
    includeDevelopment = false;
    includePlatformBinary = _: withModelClients;
  };

  sandboxTools = lib.optionals (withModelClients && stdenvNoCC.hostPlatform.isLinux) [
    bubblewrap
    socat
  ];
in
stdenvNoCC.mkDerivation {
  pname = "agent-evals";
  version = (lib.importJSON ../package.json).version;
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../package.json
      ../tsconfig.json
      ../tsconfig.build.json
      ../src
    ];
  };
  nativeBuildInputs = [
    nodejs_22
    makeBinaryWrapper
  ];
  buildPhase = ''
    ln -s ${compilerModules}/node_modules node_modules
    node node_modules/typescript/bin/tsc -p tsconfig.build.json
  '';
  installPhase = ''
    mkdir -p $out/lib/agent-evals
    cp -r dist package.json $out/lib/agent-evals/
    ln -s ${runtimeModules}/node_modules $out/lib/agent-evals/node_modules
    makeWrapper ${lib.getExe nodejs_22} $out/bin/agent-evals \
      --add-flags $out/lib/agent-evals/dist/cli.js ${
        lib.optionalString (sandboxTools != [ ]) "--prefix PATH : ${lib.makeBinPath sandboxTools}"
      }
  '';
  dontFixup = true;
  meta = {
    description = "Regression suite for AI agent instructions, scripts, hooks and MCP servers";
    license = lib.licenses.mit;
    mainProgram = "agent-evals";
  };
}
