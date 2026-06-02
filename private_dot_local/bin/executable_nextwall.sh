#!/usr/bin/env bash

CACHE_FILE="/tmp/hypr_workspace_wallpapers"
WAYPAPER_CONFIG="$HOME/.config/waypaper/config.ini"

touch "$CACHE_FILE"
WS_ID=$1


# 2. AUTOMATED WORKSPACE LOOKUP
CACHED_WALL=$(grep "^${WS_ID}:" "$CACHE_FILE" 2>/dev/null | cut -d':' -f2-)

# 1. WAYBAR BUTTON CLICK FALLBACK
if [ -z "$WS_ID" ]; then
    CACHED_WALL=""
    WS_ID=$(hyprctl activeworkspace -j | grep -oP '"name":\s*"\K[^"]+' || hyprctl activeworkspace -j | grep -oP '"id":\s*\K\d+')
fi

if [ -n "$CACHED_WALL" ] && [ -f "$CACHED_WALL" ]; then
    # Bypassing waypaper's CLI limits: Talk to swaybg directly!
    # 1. Spawn the cached wallpaper in the background cleanly
    swaybg -m fill -i "$CACHED_WALL" &
    NEW_SWAYBG_PID=$!
    sleep 0.45

    # 2. Kill the OLD swaybg process so the transition is seamless with no flashing
    pgrep swaybg | grep -v "$NEW_SWAYBG_PID" | xargs -I "{}" kill "{}" 2>/dev/null
else
    # First time visiting -> let waypaper roll the dice
    #
    if [ -n "$WS_ID" ]; then
        # We remove old cache entry
        sed -i "/^${WS_ID}:/d" "$CACHE_FILE"
    fi
    waypaper --random
    sleep 0.05
    
    # Read what it picked from the config file
    RAW_PATH=$(grep "^[[:space:]]*wallpaper[[:space:]]*=" "$WAYPAPER_CONFIG" | head -n 1 | awk -F '[[:space:]]*=[[:space:]]*' '{print $2}')

    NEW_WALL="${RAW_PATH/#\~/$HOME}"
    
    if [ -n "$NEW_WALL" ]; then
        echo "${WS_ID}:${NEW_WALL}" >> "$CACHE_FILE"
    fi
fi
