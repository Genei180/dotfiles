#!/usr/bin/env bash
# Sets a Random Wallpaper and applies the corresponding Wallust theme
# TODO: Split Logic for Selecting Image and for Setting Imagecls

set -euo pipefail

# ===== Configuration via Environment Variables =====
WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Nextcloud/ValesCloud/Wallpapers}"
ALLOWED_TAGS="${ALLOWED_TAGS:-sfw}"

# ===== Check dependencies =====
for cmd in tmsu shuf realpath; do
    if ! command -v "$cmd" &>/dev/null; then
        echo "Error: $cmd is required but not installed."
        exit 1
    fi
done

# ===== Pick a Random Wallpaper =====
cd "$WALLPAPER_DIR" || { echo "Directory $WALLPAPER_DIR does not exist"; exit 1; }

WALLPAPER=$(tmsu files "$ALLOWED_TAGS" | shuf -n 1)

if [[ -z "$WALLPAPER" ]]; then
    echo "No wallpapers found with tags: $ALLOWED_TAGS"
    exit 1
fi

WALLPAPER_PATH=$(realpath "$WALLPAPER")
echo "Setting Wallpaper: $WALLPAPER_PATH"

# ===== Set Wallpaper Based on Desktop Environment =====
case "$XDG_CURRENT_DESKTOP" in
    "KDE")
        if command -v plasma-apply-wallpaperimage &>/dev/null; then
            plasma-apply-wallpaperimage "$WALLPAPER_PATH"
        else
            echo "Warning: plasma-apply-wallpaperimage not found"
        fi
        ;;
    "Hyprland")
        if command -v swww &>/dev/null; then
            RESIZE_MODE="crop"

            # Speed Improvment? (Only do via Tags)
            # DIMENSIONS=$(identify -format "%w %h" "$WALLPAPER_PATH" 2>/dev/null || true)
            # echo "Dimensions: $DIMENSIONS"
            # read -r WIDTH HEIGHT <<< "$DIMENSIONS"

            # if [ "$HEIGHT" -gt "$WIDTH" ]; then
            #     RESIZE_MODE="fit"
            # fi

            # If it has Tag "fit" use Fit Fitting
            if tmsu tags "$WALLPAPER_PATH" | grep -qw "fit"; then
                RESIZE_MODE="fit"
            fi
            
            swww img "$WALLPAPER_PATH" \
                --resize "$RESIZE_MODE" \
                --transition-type=wipe \
                --transition-angle=30 \
                --transition-duration=0.8 \
                --transition-bezier=0.25,1,0.3,1
            mkdir -p ~/.cache/hyprlock
            ln -sf "$WALLPAPER_PATH" ~/.cache/hyprlock/wallpaper
        else
            echo "Warning: swww not found, cannot set Hyprland wallpaper"
        fi
        ;;
    *)
        echo "Unsupported desktop environment: $XDG_CURRENT_DESKTOP"
        ;;
esac

# ===== Apply Wallust Theme if Available =====
if command -v wallust &>/dev/null; then
    wallust run "$WALLPAPER_PATH"
fi
