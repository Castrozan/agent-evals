{
  lib,
  runCommandLocal,
  stdenvNoCC,
  autoPatchelfHook,
}:
{
  lockFile,
  includeDevelopment,
  includePlatformBinary,
}:
let
  inherit (stdenvNoCC) hostPlatform;

  supports =
    allowed: actual:
    allowed == [ ]
    || lib.elem actual allowed
    || (lib.any (lib.hasPrefix "!") allowed && !lib.elem "!${actual}" allowed);

  isPlatformBinary = package: package ? os || package ? cpu;

  matchesLibc = path: !hostPlatform.isLinux || lib.hasSuffix "-musl" path == hostPlatform.isMusl;

  isWanted =
    path: package:
    path != ""
    && (includeDevelopment || !(package.dev or false))
    && (
      !isPlatformBinary package
      || (
        includePlatformBinary path
        && supports (package.os or [ ]) hostPlatform.node.platform
        && supports (package.cpu or [ ]) hostPlatform.node.arch
        && matchesLibc path
      )
    );

  fetchTarball =
    package:
    import <nix/fetchurl.nix> {
      url = package.resolved;
      hash = package.integrity;
    };

  unpackPlatformBinary =
    path: package:
    stdenvNoCC.mkDerivation {
      name = lib.strings.sanitizeDerivationName "${baseNameOf path}-${package.version}";
      src = fetchTarball package;
      nativeBuildInputs = lib.optionals hostPlatform.isLinux [ autoPatchelfHook ];
      autoPatchelfIgnoreMissingDeps = true;
      dontConfigure = true;
      dontBuild = true;
      dontStrip = true;
      unpackPhase = "mkdir $out && tar --extract --gzip --file $src --strip-components=1 --directory $out";
      installPhase = "true";
    };

  wanted = lib.filterAttrs isWanted (lib.importJSON lockFile).packages;

  installCommand =
    path: package:
    if isPlatformBinary package then
      ''
        mkdir -p "$out/${dirOf path}"
        ln -s ${unpackPlatformBinary path package} "$out/${path}"
      ''
    else
      ''
        mkdir -p "$out/${path}"
        tar --extract --gzip --file ${fetchTarball package} --strip-components=1 --directory "$out/${path}"
      '';
in
runCommandLocal "node-modules" { } ''
  mkdir $out
  ${lib.concatStrings (lib.mapAttrsToList installCommand wanted)}
''
