{ ffmpeg, fetchgit, systemd }:

let
  rpiFfmpegSource = fetchgit {
    url = "https://github.com/jc-kynesim/rpi-ffmpeg.git";
    rev = "90926338d678f29a241184119a426b2548a36750";
    hash = "sha256-5s0xZW8epmWafOBRiCw/tn3pdtu1VgYdGvJIRr8ZT7w=";
  };
in
(ffmpeg.override {
  # This forked branch is based on FFmpeg 9 and retains Raspberry Pi's
  # downstream V4L2 Request API HEVC decoder, DRM PRIME output, and SAND pixel
  # formats. Keep the ABI version at 9.0 so Nixpkgs applies the FFmpeg 9 build
  # compatibility logic while sourcing the RPi implementation instead.
  version = "9.0";
  source = rpiFfmpegSource;
}).overrideAttrs (old: {
  pname = "rpi-ffmpeg";
  version = "9.0-rpi-20260817";
  __intentionallyOverridingVersion = true;

  # rpi-hevc-dec is a stateless Request API decoder. Its frames use the
  # Broadcom SAND modifier and are exported as DRM PRIME frames, so all three
  # features are required rather than FFmpeg's stateful v4l2_m2m path alone.
  configureFlags = old.configureFlags ++ [
    "--enable-sand"
    "--enable-v4l2-request"
  ];

  # The Request API probe in this RPi FFmpeg fork requires libudev. Nixpkgs'
  # normal FFmpeg package does not need it, so add the systemd development
  # output only for this TVOS-local experimental build.
  buildInputs = old.buildInputs ++ [ systemd ];

  # rpi-hevc-dec reports visible width as bytesperline for Nc12 output, while
  # the Broadcom SAND modifier needs the negotiated coded height.
  patches = (old.patches or [ ]) ++ [
    ./rpi-ffmpeg-nc12-sand-column-height.patch
  ];

  passthru = (old.passthru or { }) // {
    rpiHevcDecoder = true;
  };
})