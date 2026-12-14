# SPDX-FileCopyrightText: 2026 Simon Bruder <simon@sbruder.de>
#
# SPDX-License-Identifier: MIT OR Apache-2.0

{ lib, rustPlatform, fetchFromGitHub, pkg-config, aws-lc, openssl, zstd }:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "network-journal";
  version = "0.7.4";

  src = fetchFromGitHub {
    owner = "nerou42";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-V2qoM4AK7sYHGdniU7R05vSusa4R0esjc/FwsWYDs/c=";
  };

  cargoHash = "sha256-REiCli6+Pj2i7y6cOaIfXlrnQOWKrlYwRKGFAAO7vZU=";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ aws-lc openssl zstd ];

  postPatch = ''
    substituteInPlace src/main.rs \
      --replace-fail "/usr/share/network-journal/regexes.yaml" "$out/share/network-journal/regexes.yaml"
  '';

  postInstall = ''
    install -Dm444 regexes.yaml "$out/share/network-journal/regexes.yaml"
  '';

  checkFlags = [
    # require network connectivity
    "--skip=reports::tls_cert_validity::tests::check_expired"
    "--skip=reports::tls_cert_validity::tests::check_revoked"
    "--skip=reports::tls_cert_validity::tests::check_self_signed"
  ];

  meta = {
    description = "Collect network reports and print them to file";
    homepage = "https://github.com/nerou42/network-journal";
    license = lib.licenses.gpl3Plus;
    maintainers = with lib.maintainers; [ sbruder ];
    platforms = lib.platforms.unix;
  };
})
