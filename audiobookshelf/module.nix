# SPDX-FileCopyrightText: 2026 Simon Bruder <simon@sbruder.de>
#
# SPDX-License-Identifier: MIT OR Apache-2.0

{ config, lib, pkgs, ... }:
let
  cfg = config.services.audiobookshelf;
in
{
  disabledModules = [ "services/web-apps/audiobookshelf.nix" ];

  options = {
    services.audiobookshelf = {
      enable = lib.mkEnableOption "Audiobookshelf";
      package = lib.mkPackageOption pkgs "audiobookshelf" { };
      dynamicUser = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether the systemd service runs with DynamicUser=yes. Otherwise, a user/group audiobookshelf will be created.";
      };
      libraryDirectories = lib.mkOption {
        type = lib.types.listOf lib.types.path;
        default = [ ];
        description = "List of directories that should be made available to audiobookshelf.";
      };
      environment = lib.mkOption {
        type = lib.types.submodule {
          freeformType = lib.types.attrsOf lib.types.str;

          options = {
            HOST = lib.mkOption {
              description = "The host audiobookshelf should listen on";
              default = "127.0.0.1";
              type = lib.types.str;
            };
            PORT = lib.mkOption {
              description = "The port audiobookshelf should listen on";
              default = "3333";
              type = lib.types.str;
            };
          };
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.audiobookshelf = {
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      inherit (cfg) environment;

      serviceConfig = {
        ExecStart = "${lib.getExe cfg.package}";
        DynamicUser = cfg.dynamicUser;
        User = "audiobookshelf";
        Group = "audiobookshelf";
        CacheDirectory = "audiobookshelf";
        RuntimeDirectory = "audiobookshelf";
        StateDirectory = "audiobookshelf";

        WorkingDirectory = "%S/audiobookshelf";
        RootDirectory = "%t/audiobookshelf";

        # next.js does not support setting a cache path outside of the distribution bundle (which is read-only)
        BindReadOnlyPaths = [
          "/etc/resolv.conf"
          "/etc/ssl"
          "/etc/static"
          builtins.storeDir
        ];
        BindPaths = [
          "%C/audiobookshelf:${cfg.package.client}/.next/cache"
        ] ++ cfg.libraryDirectories;

        CapabilityBoundingSet = null;
        DeviceAllow = null;
        LockPersonality = true;
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateMounts = true;
        PrivateTmp = true;
        PrivateUsers = true;
        ProcSubset = "pid";
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHome = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectProc = "invisible";
        ProtectSystem = "strict";
        RemoveIPC = true;
        RestrictAddressFamilies = [ "AF_INET" "AF_INET6" ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        SystemCallArchitectures = "native";
        SystemCallFilter = [ "@system-service" "~@resources" "~@privileged" "@chown" ];
      };
    };

    users = lib.mkIf (!cfg.dynamicUser) {
      users.audiobookshelf = {
        isSystemUser = true;
        group = "audiobookshelf";
      };
      groups.audiobookshelf = { };
    };
  };
}
