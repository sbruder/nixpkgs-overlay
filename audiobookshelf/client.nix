# SPDX-FileCopyrightText: 2026 Simon Bruder <simon@sbruder.de>
#
# SPDX-License-Identifier: MIT OR Apache-2.0

{ lib
, nodejs_26
, pnpm_12
, writeText
, stdenv
, fetchFromGitHub
, fetchPnpmDeps
, pnpmConfigHook
, pnpmBuildHook
, runCommand
}:
let
  nodejs = nodejs_26;
  pnpm = pnpm_12;

  noopRewriteBasePathScript = writeText "rewriteBuildBasePath.mjs" /* javascript */ ''
    // adapted from upstream, removing everything that is not necessary at runtime
    // SPDX-SnippetBegin
    // SPDX-License-Identifier: GPL-3.0-only
    // SPDX-SnippetCopyrightText: 2026 mikiher <mikiher@gmail.com>
    function normalizeBasePath(basePath) {
      if (!basePath)
        return ''';
      const trimmed = basePath.trim();
      if (!trimmed || trimmed === '/')
        return ''';
      const withLeadingSlash = trimmed.startsWith('/') ? trimmed : `/''${trimmed}`;
      return withLeadingSlash.endsWith('/') ? withLeadingSlash.slice(0, -1) : withLeadingSlash;
    }
    // SPDX-SnippetEnd
    export function rewriteBuildBasePath(distDir, basePath) {
      return false;
    }
  '';
in
stdenv.mkDerivation (finalAttrs: {
  pname = "audiobookshelf-client-react";
  version = "1.0.1";

  src = fetchFromGitHub {
    owner = "audiobookshelf";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-AgS5IWV6s8KQGlZI/a+k9a+GHz8QaZ4YacbG/DaWBEs=";
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm;
    fetcherVersion = 5;
    hash = "sha256-Wj4ExP3aisdaZo0JKeLhGFa4HknfFAxRaQsneTJjp3o=";
  };

  nativeBuildInputs = [
    nodejs
    pnpmConfigHook
    pnpmBuildHook
    pnpm
  ];

  postBuild = ''
    pnpm assemble-runtime
  '';

  installPhase = ''
    runHook preInstall

    mv dist/client-react $out

    runHook postInstall
  '';

  passthru = {
    prepatched = basePath: runCommand "${finalAttrs.pname}-prepatched-${finalAttrs.version}" { nativeBuildInputs = [ nodejs ]; inherit (finalAttrs) pname version meta; } ''
      cp --no-preserve=mode -r ${finalAttrs.finalPackage} $out
      node -e "import { rewriteBuildBasePath } from '$out/scripts/rewriteBuildBasePath.mjs'; rewriteBuildBasePath('$out/.next', '${basePath}')"
      rm -r $out/.next/abs-base-path-snapshot

      grep 'export const BASE_PATH_PLACEHOLDER = ' $out/scripts/rewriteBuildBasePath.mjs >> rewriteBuildBasePath.mjs
      echo "export function getConfiguredBasePath() { return normalizeBasePath('${basePath}'); }" >> rewriteBuildBasePath.mjs
      cat rewriteBuildBasePath.mjs ${noopRewriteBasePathScript} > $out/scripts/rewriteBuildBasePath.mjs
    '';
  };

  meta = {
    description = "Self-hosted audiobook and podcast server (client)";
    homepage = "https://audiobookshelf.org/";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ sbruder ];
    sourceProvenance = lib.sourceTypes.fromSource;
  };
})
