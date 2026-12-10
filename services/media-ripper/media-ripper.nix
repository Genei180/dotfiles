{ config, lib, pkgs, ... }:
let
  cfg = config.services.mediaRipper;
  handBrake = "${pkgs.handbrake}/bin/HandBrakeCLI";
  ffprobe = "${pkgs.ffmpeg}/bin/ffprobe";
in
{
  options.services.mediaRipper = {
    enable = lib.mkEnableOption "Jellyfin and FreeMKV Library";

    mediaRoot = lib.mkOption {
      type = lib.types.str;
      default = "";
      example = "/mnt/media";
      description = ''
        Absolute mount point of the media disk. The service creates movies, tv,
        incoming, Jellyfin, and FreeMKV state directories below it. Leave empty
        to keep the media stack disabled until the disk is installed and mounted.
      '';
    };

    opticalDrive = lib.mkOption {
      type = lib.types.str;
      default = "/dev/sr0";
      description = "Compatibility default for the first optical drive.";
    };

    opticalDrives = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ cfg.opticalDrive ];
      example = [ "/dev/sr0" "/dev/sr1" ];
      description = "Optical drive paths expected on the host.";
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
      home = "${cfg.mediaRoot}/freemkv";
      createHome = true;
      extraGroups = [ "cdrom" "video" ];
    };

    systemd.tmpfiles.rules = [
      "d ${cfg.mediaRoot} 0775 root arm -"
      "d ${cfg.mediaRoot}/movies 0775 arm arm -"
      "d ${cfg.mediaRoot}/tv 0775 arm arm -"
      "d ${cfg.mediaRoot}/incoming 0775 arm arm -"
      "d ${cfg.mediaRoot}/incoming/freemkv 0775 arm arm -"
      "d ${cfg.mediaRoot}/incoming/freemkv/output 0775 arm arm -"
      "d ${cfg.mediaRoot}/incoming/freemkv/staging 0775 arm arm -"
      "d ${cfg.mediaRoot}/incoming/freemkv/failed 0775 arm arm -"
      "d ${cfg.mediaRoot}/jellyfin/config 0775 root root -"
      "d ${cfg.mediaRoot}/jellyfin/cache 0775 root root -"
      "d ${cfg.mediaRoot}/freemkv/config 0775 arm arm -"
      "d ${cfg.mediaRoot}/freemkv/logs 0775 arm arm -"
      "d ${cfg.mediaRoot}/freemkv/logs/handbrake 0775 arm arm -"
    ];

    services.podmanCompose = {
      enable = true;
      name = "media-ripper";
      composeFile = ./podman-compose.yaml;
      requiredMounts = [ cfg.mediaRoot ];
      updateOnCalendar = "*-*-* 03:45:00";
      environment.MEDIA_ROOT = cfg.mediaRoot;
    };

    # FreeMKV Library owns disc detection, rip state, and its web dashboard.
    # It writes completed MKVs below incoming/freemkv/output. This independent
    # hand-off retains failed source files and deletes a source only after a
    # completed HandBrake transcode reaches Jellyfin's movie library.
    systemd.services.media-ripper-handbrake = {
      description = "Transcode FreeMKV output for Jellyfin";
      wantedBy = [ "multi-user.target" ];
      requires = [ "podman-compose-media-ripper.service" ];
      after = [ "podman-compose-media-ripper.service" "systemd-tmpfiles-setup.service" ];
      unitConfig.RequiresMountsFor = [ cfg.mediaRoot ];
      path = with pkgs; [ bash coreutils findutils gnugrep ];
      serviceConfig = {
        Type = "simple";
        User = "arm";
        Group = "arm";
        Restart = "always";
        RestartSec = "30s";
        UMask = "0002";
      };
      script = ''
        set -u

        input_root=${cfg.mediaRoot}/incoming/freemkv/output
        failed_root=${cfg.mediaRoot}/incoming/freemkv/failed
        movie_root=${cfg.mediaRoot}/movies
        log_root=${cfg.mediaRoot}/freemkv/logs/handbrake

        mkdir -p "$input_root" "$failed_root" "$movie_root" "$log_root"

        while true; do
          # FreeMKV publishes finished source MKVs here. Ignore this worker's
          # own in-progress encode files: they are valid Matroska only after
          # HandBrake closes them, and must never be queued as new sources.
          find "$input_root" -type f -iname '*.mkv' ! -name '*.handbrake.mkv' -mmin +2 -print0 2>/dev/null |
            while IFS= read -r -d "" source; do
              lock="$source.handbrake.lock"
              [ -e "$lock" ] && continue
              : > "$lock" || continue

              base=$(basename "$source")
              stem=''${base%.*}
              stamp=$(date -u +%Y%m%dT%H%M%SZ)
              safe_stem=$(printf '%s' "$stem" | tr '/[:space:]' '__' | tr -cd '[:alnum:]_.-')
              log="$log_root/''${stamp}_''${safe_stem}.log"
              tmp="$source.handbrake.mkv"

              {
                echo "[$(date -Is)] source=$source"
                height=$(${ffprobe} -v error -select_streams v:0 -show_entries stream=height \
                  -of default=nokey=1:noprint_wrappers=1 "$source" 2>/dev/null || true)

                # Existing ARM profiles are preserved. SD sources are DVD;
                # HD/UHD sources use the Blu-ray profile.
                if [ -n "$height" ] && [ "$height" -le 576 ]; then
                  echo "[$(date -Is)] profile=dvd height=$height"
                  ${handBrake} --input "$source" --output "$tmp" \
                    --subtitle scan -F --encoder x265 --quality 18 --encoder-preset slow \
                    --encoder-profile main --encoder-level 4.1 --vfr --comb-detect --decomb \
                    --all-audio --aencoder av_aac -B 384
                else
                  echo "[$(date -Is)] profile=bluray height=''${height:-unknown}"
                  ${handBrake} --input "$source" --output "$tmp" \
                    --subtitle scan -F --encoder x265_10bit --quality 17 --encoder-preset slow \
                    --encoder-profile main10 --encoder-level 5.1 --vfr \
                    --all-audio --aencoder av_aac -B 512
                fi
              } >> "$log" 2>&1
              result=$?

              if [ "$result" -eq 0 ] && [ -s "$tmp" ]; then
                destination="$movie_root/$base"
                number=1
                while [ -e "$destination" ]; do
                  destination="$movie_root/$''${stem} ($number).mkv"
                  number=$((number + 1))
                done
                mv "$tmp" "$destination"
                rm -f "$source" "$lock"
                echo "[$(date -Is)] success destination=$destination" >> "$log"
              else
                rm -f "$tmp"
                failed="$failed_root/$''${stamp}_$base"
                mv "$source" "$failed"
                rm -f "$lock"
                echo "[$(date -Is)] failed exit_code=$result source_moved=$failed" >> "$log"
              fi
            done
          sleep 60
        done
      '';
    };

    networking.firewall.allowedTCPPorts = [
      8080 # FreeMKV Library dashboard and logs
      8096 # Jellyfin HTTP
    ];
  };
}
