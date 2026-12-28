# SPDX-FileCopyrightText: 2026 Simon Bruder <simon@sbruder.de>
#
# SPDX-License-Identifier: MIT OR Apache-2.0

{ lib
, nodejs_26
, pnpm_12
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
in
stdenv.mkDerivation (finalAttrs: {
  pname = "audiobookshelf-client-react";
  version = "1.1.0";

  src = fetchFromGitHub {
    owner = "audiobookshelf";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-LZHoo6Q93e2K+6heXYyYbwPG3Iaii+z/kJaj1gjNFt0=";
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
    prepatched = basePath: runCommand "${finalAttrs.pname}-prepatched-${finalAttrs.version}" { nativeBuildInputs = [ nodejs ]; inherit (finalAttrs) pname version meta; passthru = { inherit basePath; }; } ''
      cp --no-preserve=mode -r ${finalAttrs.finalPackage} $out
      node -e "import { rewriteBuildBasePath } from '$out/scripts/rewriteBuildBasePath.mjs'; if (!rewriteBuildBasePath('$out/.next', '${basePath}')) throw new Error('Base path could not be applied')"
      # required for bind mount in systemd unit (target directory must exist as it is read-only)
      mkdir $out/.next/cache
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
