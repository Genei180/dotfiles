{ config, ...}:
{
  wayland.windowManager.hyprland = {
    settings = {
      monitor = [
        # Main Monitor
        "eDP-1, preferred, 0x0, 1"

        # Left monitor (DP‑2) — place to the left of main
        "DP-2, preferred, auto-left, 1"

        # Rightmost monitor (DP‑3) — place to the right of main
        "DP-3, preferred, auto-right, 1"
      ];
    };
  };
}
