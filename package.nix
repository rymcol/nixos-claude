{
  lib,
  stdenvNoCC,
  fetchurl,
  makeBinaryWrapper,
  autoPatchelfHook,
  alsa-lib,
  procps,
  ripgrep,
  bubblewrap,
  socat,
  # Version and per-platform sha256 checksums, written by scripts/update.sh
  # from Anthropic's release manifest.
  sources ? lib.importJSON ./sources.json,
}:
let
  inherit (stdenvNoCC) hostPlatform;

  # Nix system -> upstream platform directory.
  upstreamPlatforms = {
    x86_64-linux = "linux-x64";
    aarch64-linux = "linux-arm64";
    aarch64-darwin = "darwin-arm64";
  };

  platform =
    upstreamPlatforms.${hostPlatform.system}
      or (throw "claude-code: unsupported system ${hostPlatform.system}");
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "claude-code";
  inherit (sources) version;

  # The official self-contained binary, straight from Anthropic's CDN.
  src = fetchurl {
    url = "https://downloads.claude.ai/claude-code-releases/${finalAttrs.version}/${platform}/claude";
    sha256 = sources.platforms.${platform};
  };

  dontUnpack = true;
  dontBuild = true;
  # The binary is a Bun executable with its payload appended; stripping breaks it.
  dontStrip = true;
  strictDeps = true;

  nativeBuildInputs = [ makeBinaryWrapper ] ++ lib.optionals hostPlatform.isElf [ autoPatchelfHook ];

  installPhase = ''
    runHook preInstall

    install -Dm755 $src $out/bin/.claude-unwrapped

    # Nix owns the install, so the self-updater and its install checks are off.
    # ripgrep, procps and the Linux sandbox helpers come from nixpkgs.
    makeBinaryWrapper $out/bin/.claude-unwrapped $out/bin/claude \
      --inherit-argv0 \
      --set DISABLE_AUTOUPDATER 1 \
      --set DISABLE_INSTALLATION_CHECKS 1 \
      --set USE_BUILTIN_RIPGREP 0 \
      ${lib.optionalString hostPlatform.isLinux "--prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ alsa-lib ]}"} \
      --prefix PATH : ${
        lib.makeBinPath (
          [
            procps
            ripgrep
          ]
          ++ lib.optionals hostPlatform.isLinux [
            bubblewrap
            socat
          ]
        )
      }

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    export HOME=$(mktemp -d)
    $out/bin/claude --version | grep -F "${finalAttrs.version}"

    runHook postInstallCheck
  '';

  meta = {
    description = "Claude Code, Anthropic's agentic coding tool for the terminal";
    homepage = "https://claude.com/product/claude-code";
    changelog = "https://github.com/anthropics/claude-code/blob/main/CHANGELOG.md";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames upstreamPlatforms;
    mainProgram = "claude";
  };
})
