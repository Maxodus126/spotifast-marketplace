#!/bin/sh
# Copyright 2019 khanhas. GPL license.
# Edited from project Denoland install script (https://github.com/denoland/deno_install)

set -e

   
# download uri
releases_uri=https://github.com/Maxodus126/spotifast-marketplace/releases
if [ $# -gt 0 ]; then
	tag=$1
else
	tag=$(curl -LsH 'Accept: application/json' $releases_uri/latest)
	tag=${tag%\,\"update_url*}
	tag=${tag##*tag_name\":\"}
	tag=${tag%\"}
fi

tag=${tag#v}

echo "FETCHING Version $tag"

download_uri=$releases_uri/download/v$tag/marketplace.zip
    default_color_uri="https://raw.githubusercontent.com/Maxodus126/spotifast-marketplace/main/resources/color.ini"

SPICETIFY_CONFIG_DIR="$SPICETIFY_CONFIG"
if [ -z "$SPICETIFY_CONFIG_DIR" ]; then
	SPICETIFY_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/spotifast"
fi
INSTALL_DIR="$SPICETIFY_CONFIG_DIR/CustomApps"

if [ ! -d "$INSTALL_DIR" ]; then
    echo "MAKING FOLDER  $INSTALL_DIR";
    mkdir -p "$INSTALL_DIR"
fi

TAR_FILE="$INSTALL_DIR/marketplace.zip"

echo "DOWNLOADING $download_uri"
curl --fail --location --progress-bar --output "$TAR_FILE" "$download_uri"
cd "$INSTALL_DIR"

echo "EXTRACTING"
unzip -q -d "$INSTALL_DIR/marketplace-tmp" -o "$TAR_FILE"

# Release zip contains a single *-dist folder; find it instead of hardcoding the name
DIST_DIR=$(find "$INSTALL_DIR/marketplace-tmp" -maxdepth 1 -type d ! -path "$INSTALL_DIR/marketplace-tmp" | head -n 1)
if [ -z "$DIST_DIR" ]; then
    echo "Marketplace archive has no top-level folder" >&2
    exit 1
fi
echo "COPYING"
rm -rf "$INSTALL_DIR/marketplace/"
mv "$DIST_DIR" "$INSTALL_DIR/marketplace"

if [ ! -f "$INSTALL_DIR/marketplace/index.js" ]; then
    echo "Marketplace installation failed: index.js not found after extraction." >&2
    exit 1
fi

echo "INSTALLING"
cd "$INSTALL_DIR/marketplace"

# Remove old custom app name if exists
spotifast config custom_apps spicetify-marketplace-

# Color injection fix
spotifast config inject_css 1
spotifast config replace_colors 1

current_theme=$(spotifast config current_theme)
if [ ${#current_theme} -le 3 ]; then
    echo "No theme selected, using placeholder theme"
    if [ ! -d "$SPICETIFY_CONFIG_DIR/Themes/marketplace" ]; then
        echo "MAKING FOLDER  $SPICETIFY_CONFIG_DIR/Themes/marketplace";
        mkdir -p "$SPICETIFY_CONFIG_DIR/Themes/marketplace"
    fi
    # Placeholder theme; written locally with no network dependency.
    printf '[Marketplace]\n' > "$SPICETIFY_CONFIG_DIR/Themes/marketplace/color.ini"
    spotifast config current_theme marketplace;
fi

if spotifast config custom_apps marketplace ; then
    echo "Added to config!"
    echo "APPLYING"
    spotifast apply
else
    echo "Command failed"
    echo "Please run \`spotifast config custom_apps marketplace\` manually "
    echo "Next run \`spotifast apply\`"
fi

echo "CLEANING UP"
rm -rf "$TAR_FILE" "$INSTALL_DIR/marketplace-tmp/"
