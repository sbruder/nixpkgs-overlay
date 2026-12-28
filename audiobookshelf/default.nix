# SPDX-FileCopyrightText: 2026 Simon Bruder <simon@sbruder.de>
#
# SPDX-License-Identifier: MIT OR Apache-2.0

{ lib, callPackage, runCommand, makeWrapper, jq, routerBasePath ? "" }:
let
  server = callPackage ./server.nix { };
  client = (callPackage ./client.nix { }).prepatched routerBasePath;
in
runCommand "audiobookshelf-wrapped-${server.version}"
{
  nativeBuildInputs = [
    makeWrapper
  ];

  passthru = {
    inherit server client;
  };

  inherit (server) meta;
}
  ''
    requiredClientVersion="$(${lib.getExe jq} -r .clientReactRelease ${server.src}/package.json)"
    if [ "$requiredClientVersion" != "v${client.version}" ]; then
      echo "Client version mismatch (required $requiredClientVersion, has v${client.version})" >&2
      exit 1
    fi

    makeWrapper ${server}/bin/audiobookshelf $out/bin/audiobookshelf \
      --set REACT_CLIENT_PATH ${lib.escapeShellArg client} \
      --set ROUTER_BASE_PATH ${lib.escapeShellArg client.basePath}
  ''
