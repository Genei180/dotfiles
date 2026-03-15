#!/usr/bin/env bash
set -euo pipefail

API_KEY="${WALLHAVEN_API_KEY:?}"
DEST="${WALLHAVEN_DEST:-$PWD}"
USERNAME="${WALLHAVEN_USER:?}" 

# Initialize tmsu database if missing
if [ ! -d "$DEST/.tmsu" ]; then
  echo "Initializing tmsu database in $DEST"
  (cd "$DEST" && tmsu init)
fi

DEST="$DEST/Wallhaven"
mkdir -p "$DEST"
cd "$DEST"

# TODO: CHeck if API Key is Valid.
# Failure: jq: error (at <stdin>:0): Cannot iterate over null (null) is not easy to understand

# TODO: Delete Removed Entries?
# Repair Database via "tmsu repair --remove"

# Get collections
collections=$(curl -s "https://wallhaven.cc/api/v1/collections?apikey=$API_KEY" | jq -c '.data[]')

for col in $collections; do
    col_id=$(echo "$col" | jq -r '.id')
    col_label=$(echo "$col" | jq -r '.label' | tr ' ' '_')

    echo "Syncing collection: $col_label"

    page=1
    last_page=1

    while [ "$page" -le "$last_page" ]; do
        # Fetch the correct page
        response=$(curl -s "https://wallhaven.cc/api/v1/collections/$USERNAME/$col_id?page=$page&apikey=$API_KEY")

        # Update last_page from API metadata
        last_page=$(echo "$response" | jq -r '.meta.last_page')
        echo "Processing page $page / $last_page"

        # Process each wallpaper as a JSON object
        echo "$response" | jq -c '.data[]' | while read -r wp; do
            url=$(echo "$wp" | jq -r '.path')
            filename=$(basename "$url")
            target="$DEST/$filename"

            if [ ! -f "$target" ]; then
                echo "Downloading $filename"
                curl -L "$url" -o "$target"
            else 
                echo "Exists: $filename"
            fi

           

            # Purity tag
            purity=$(echo "$wp" | jq -r '.purity')
            case "$purity" in
                sfw) tmsu tag "$target" sfw ;;
                sketchy) tmsu tag "$target" sketchy ;;
                nsfw) tmsu tag "$target" nsfw ;;
            esac

            # Reddish color detection -> night tag
            for hex in $(echo "$wp" | jq -r '.colors[]'); do
                hex="${hex#\#}"
                r=$((16#${hex:0:2}))
                g=$((16#${hex:2:2}))
                b=$((16#${hex:4:2}))

                # Skip very light colors (white-ish)
                if [ "$r" -ge 240 ] && [ "$g" -ge 180 ] && [ "$b" -ge 180 ]; then
                    continue
                fi

                # Check reddish
                if [ "$r" -ge 120 ] && [ "$r" -gt "$g" ] && [ "$r" -gt "$b" ]; then
                    tmsu tag "$target" night
                    echo "Tagged as night (reddish)"
                    break
                fi
            done
        done

        page=$((page + 1))
    done
done

echo "Done syncing personal collections."
