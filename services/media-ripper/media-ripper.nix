{ config, lib, pkgs, ... }:
let
  cfg = config.services.mediaRipper;
in
{
  options.services.mediaRipper = {
    enable = lib.mkEnableOption "Jellyfin and Automatic Ripping Machine";

    mediaRoot = lib.mkOption {
      type = lib.types.str;
      default = "";
      example = "/mnt/media";
      description = ''
        Absolute mount point of the media disk. The service creates movies, tv,
        unidentified, incoming, jellyfin, and arm directories below it. Leave
        empty to keep the media stack disabled until the disk is installed and
        mounted.
      '';
    };

    opticalDrive = lib.mkOption {
      type = lib.types.str;
      default = "/dev/sr0";
      description = "Optical drive device passed to Automatic Ripping Machine.";
    };

    opticalDrives = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ cfg.opticalDrive ];
      example = [ "/dev/sr0" "/dev/sr1" ];
      description = "Optical drive device paths passed to Automatic Ripping Machine.";
    };

  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.mediaRoot != "";
        message = "Set services.mediaRipper.mediaRoot to the mounted media disk path before enabling the media-ripper stack.";
      }
      {
        assertion = lib.hasPrefix "/" cfg.mediaRoot;
        message = "services.mediaRipper.mediaRoot must be an absolute path.";
      }
      {
        assertion = cfg.opticalDrives != [ ] && lib.all (drive: lib.hasPrefix "/dev/" drive) cfg.opticalDrives;
        message = "services.mediaRipper.opticalDrives must be a non-empty list of absolute /dev paths.";
      }
    ];

    users.groups.arm.gid = 995;
    users.users.arm = {
      isSystemUser = true;
      group = "arm";
      uid = 995;
      home = "${cfg.mediaRoot}/arm/home";
      createHome = true;
      extraGroups = [ "cdrom" "video" ];
    };

    systemd.tmpfiles.rules = [
      # ARM validates that COMPLETED_PATH itself is writable before it starts
      # a job. It uses this root to create movies/, tv/, or unidentified/.
      "d ${cfg.mediaRoot} 0775 root arm -"
      "d ${cfg.mediaRoot}/movies 0775 arm arm -"
      "d ${cfg.mediaRoot}/tv 0775 arm arm -"
      "d ${cfg.mediaRoot}/unidentified 0775 arm arm -"
      "d ${cfg.mediaRoot}/incoming 0775 arm arm -"
      "d ${cfg.mediaRoot}/incoming/raw 0775 arm arm -"
      "d ${cfg.mediaRoot}/incoming/transcode 0775 arm arm -"
      "d ${cfg.mediaRoot}/jellyfin/config 0775 root root -"
      "d ${cfg.mediaRoot}/jellyfin/cache 0775 root root -"
      "d ${cfg.mediaRoot}/arm/config 0775 arm arm -"
      "d ${cfg.mediaRoot}/arm/home 0775 arm arm -"
    ];

    # ARM creates final output below COMPLETED_PATH/{movies,tv,unidentified}.
    # Point that root at the same bind mount that exposes Jellyfin's permanent
    # libraries, while keeping its raw and transcode work files in incoming.
    # DELRAWFILES keeps successful jobs from accumulating intermediate files.
    systemd.services.media-ripper-arm-config = {
      description = "Configure ARM output paths for Jellyfin libraries";
      wantedBy = [ "multi-user.target" ];
      after = [ "systemd-tmpfiles-setup.service" ];
      before = [ "podman-compose-media-ripper.service" ];
      unitConfig.RequiresMountsFor = [ cfg.mediaRoot ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        config_file=${cfg.mediaRoot}/arm/config/arm.yaml

        # ARM creates arm.yaml on its first start. Preserve that first-run
        # behavior, then enforce the paths before every later stack start.
        if [ ! -f "$config_file" ]; then
          exit 0
        fi

        # ARM's web UI saves metadata-provider settings, including
        # OMDB_API_KEY, directly to this persistent file.  The container runs
        # as the dedicated arm user, so it must own the file rather than only
        # the containing directory.
        chown arm:arm "$config_file"
        chmod 0644 "$config_file"

        # DVDs are low-resolution, often interlaced sources. Do not inherit
        # ARM's HQ 720p30 preset: its hidden 30 fps ceiling duplicates frames
        # on 25 fps PAL discs. The direct x265 profile instead preserves source
        # timing and automatic anamorphic geometry, at RF 18 with the slow
        # film frames are not needlessly deinterlaced. Select every source
        # audio track and encode it as AAC for reliable HTML/HLS playback;
        # HandBrake's automatic mixdown retains a source 5.1 layout instead of
        # reducing it to stereo. These values apply to future DVD jobs; an
        # already-running HandBrake process keeps the arguments it was started
        # with.
        # arguments it was started with.
        ${lib.getExe pkgs.gnused} -i \
          -e 's|^RAW_PATH:.*|RAW_PATH: "/home/arm/media/incoming/raw/"|' \
          -e 's|^TRANSCODE_PATH:.*|TRANSCODE_PATH: "/home/arm/media/incoming/transcode/"|' \
          -e 's|^COMPLETED_PATH:.*|COMPLETED_PATH: "/home/arm/media/"|' \
          -e 's|^DELRAWFILES:.*|DELRAWFILES: true|' \
          -e 's|^HB_PRESET_DVD:.*|HB_PRESET_DVD: ""|' \
          -e 's|^HB_ARGS_DVD:.*|HB_ARGS_DVD: "--subtitle scan -F --encoder x265 --quality 18 --encoder-preset slow --encoder-profile main --encoder-level 4.1 --vfr --comb-detect --decomb --all-audio --aencoder av_aac -B 384"|' \
          -e 's|^HB_PRESET_BD:.*|HB_PRESET_BD: ""|' \
          -e 's|^HB_ARGS_BD:.*|HB_ARGS_BD: "--subtitle scan -F --encoder x265_10bit --quality 17 --encoder-preset slow --encoder-profile main10 --encoder-level 5.1 --vfr --all-audio --aencoder av_aac -B 512"|' \
          "$config_file"
      '';
    };

    services.podmanCompose = {
      enable = true;
      name = "media-ripper";
      composeFile = ./podman-compose.yaml;
      requiredMounts = [ cfg.mediaRoot ];
      updateOnCalendar = "*-*-* 03:45:00";
      environment = {
        MEDIA_ROOT = cfg.mediaRoot;
        OPTICAL_DRIVE_0 = builtins.elemAt cfg.opticalDrives 0;
        OPTICAL_DRIVE_1 = if builtins.length cfg.opticalDrives > 1 then builtins.elemAt cfg.opticalDrives 1 else "/dev/null";
        ARM_UID = toString config.users.users.arm.uid;
        ARM_GID = toString config.users.groups.arm.gid;
      };
    };

    systemd.services.podman-compose-media-ripper = {
      requires = [ "media-ripper-arm-config.service" ];
      after = [ "media-ripper-arm-config.service" ];
    };

    networking.firewall.allowedTCPPorts = [
      8080 # Automatic Ripping Machine UI
      8096 # Jellyfin HTTP
    ];
  };
}