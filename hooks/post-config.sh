#!/bin/bash
# ============================================================
# Windrose – post-config hook
# Generates ServerDescription.json from environment variables.
#
# Windrose uses JSON config files instead of INI. This hook
# generates the JSON from env vars after defaults are loaded.
#
# Config paths:
#   ServerDescription.json -> Root of server directory
#   WorldDescription.json  -> Auto-generated on first start
# ============================================================

SERVER_DIR="${STEAM_INSTALL_DIR:-/home/steam/serverdata}"
# Windrose reads ServerDescription.json from the R5/ subdirectory
CONFIG_FILE="${SERVER_DIR}/R5/ServerDescription.json"

# ── Generate ServerDescription.json ─────────────────────────
# Create target directory if it does not exist yet (first start,
# before SteamCMD has downloaded the game files).
mkdir -p "$(dirname "${CONFIG_FILE}")"

if [ -d "${SERVER_DIR}" ]; then
    log "Generating Windrose ServerDescription.json..."

    # Determine boolean values for JSON
    IS_PASSWORD_PROTECTED="false"
    if [ -n "${Password:-}" ] && [ "${Password}" != "" ]; then
        IS_PASSWORD_PROTECTED="true"
    fi

    # Use existing PersistentServerId and InviteCode if config exists,
    # otherwise let the server generate them on first start
    PERSISTENT_ID=""
    INVITE_CODE=""
    if [ -f "${CONFIG_FILE}" ]; then
        PERSISTENT_ID=$(grep -o '"PersistentServerId"[[:space:]]*:[[:space:]]*"[^"]*"' "${CONFIG_FILE}" 2>/dev/null | head -1 | sed 's/.*: *"//;s/"$//' || echo "")
        INVITE_CODE=$(grep -o '"InviteCode"[[:space:]]*:[[:space:]]*"[^"]*"' "${CONFIG_FILE}" 2>/dev/null | head -1 | sed 's/.*: *"//;s/"$//' || echo "")
    fi

    # Build the JSON config
    cat > "${CONFIG_FILE}" << JSONEOF
{
    "Version": 1,
    "ServerDescription_Persistent": {
        "PersistentServerId": "${PERSISTENT_ID}",
        "InviteCode": "${INVITE_CODE}",
        "IsPasswordProtected": ${IS_PASSWORD_PROTECTED},
        "Password": "${Password:-}",
        "ServerName": "${ServerName:-}",
        "MaxPlayerCount": ${MaxPlayerCount:-4},
        "UserSelectedRegion": "${UserSelectedRegion:-EU}",
        "UseDirectConnection": ${UseDirectConnection:-true},
        "DirectConnectionServerAddress": "${DirectConnectionServerAddress:-0.0.0.0}",
        "DirectConnectionServerPort": ${DirectConnectionServerPort:-7777},
        "DirectConnectionProxyAddress": "${DirectConnectionProxyAddress:-0.0.0.0}"
    }
}
JSONEOF

    log "ServerDescription.json written to ${CONFIG_FILE}"
else
    log "Server directory not found yet, skipping config generation."
fi
