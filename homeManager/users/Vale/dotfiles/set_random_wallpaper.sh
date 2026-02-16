#!/usr/bin/env bash
# Sets a Random Wallpaper
# and applies the corresponding Wallust theme

# Directory
WALLPAPER_DIR="$HOME/Nextcloud/ValesCloud/Wallpapers/"

# Pick a Random Wallpaper
WALLPAPER=$(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" \) | shuf -n 1)

if [[ -z "WALLPAPER" ]]; then
    echo "No Wallpapers found in $WALLPAPER_DIR"
    exit 1
fi

echo "Setting Wallpaper: $Wallpaper"

# On Plasma
if [[ "$XDG_CURRENT_DESKTOP" == "KDE" ]]; then
    plasma-apply-wallpaperimage "$WALLPAPER"
fi

# On Hyprland
if [[ "$XDG_CURRENT_DESKTOP" == "Hyprland" ]]; then
    swww img "$WALLPAPER"
fi


if command -v wallust &>/dev/null; then
    # Apply Theme Automatically
    wallust run "$WALLPAPER"
fi
